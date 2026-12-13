//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Fixed point arithemtics, implementation.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit m_fixed;

{$I Doom32.inc}

interface

uses
  d_delphi;

//
// Fixed point, 32bit as 16.16.
//

const
  FRACBITS = 16;
  FRACUNIT = 1 shl FRACBITS;

type
  fixed_t = integer;
  Pfixed_t = ^fixed_t;
  fixed_tArray = packed array[0..$FFFF] of fixed_t;
  Pfixed_tArray = ^fixed_tArray;
  fixed64_t = int64;
  fixedfloat_t = double;

//==============================================================================
//
// FixedDiv_Positive
//
//==============================================================================

//==============================================================================
//
// FloatDiv
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TEngineFixedRoutines = class sealed
  public
    /// <summary>
    ///   The product of two 16.16 numbers: (ALeft * ARight) shr 16 on 64 bits, the low 32 bits
    /// </summary>
    class function FixedMul(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   FixedMul shifted left by 3 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl3(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   FixedMul shifted left by 4 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl4(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   FixedMul shifted left by 5 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl5(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   FixedMul shifted left by 8 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl8(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   FixedMul shifted left by 10 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl10(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   FixedMul shifted left by 14 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl14(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   (ALeft * ARight) shr 19
    /// </summary>
    class function FixedMulDiv8(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   (ALeft * ARight) shr 20
    /// </summary>
    class function FixedMulDiv16(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   (ALeft * ARight) shr 24
    /// </summary>
    class function FixedMulDiv256(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   The product rounded to the nearest, halves to the even one
    /// </summary>
    class function FixedMulEx(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   (ALeft sar 8) * (ARight sar 8) in fixed point
    /// </summary>
    class function FixedMul88(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   (ALeft sar 8) * ARight in fixed point
    /// </summary>
    class function FixedMul8(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   ALeft * (ARight sar 16): ARight is read as an integer
    /// </summary>
    class function FixedIntMul(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   (ALeft sar 16) * ARight: ALeft is read as an integer
    /// </summary>
    class function IntFixedMul(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   ADividend / ADivisor in fixed point, saturated when the quotient does not fit
    /// </summary>
    class function FixedDiv(const ADividend, ADivisor: fixed_t): fixed_t; static;
    /// <summary>
    ///   The division of the unsigned values, MAXINT when the quotient does not fit
    /// </summary>
    class function FixedDivLW(const ADividend, ADivisor: LongWord): LongWord; static;
    /// <summary>
    ///   The division with only the zero divisor checked
    /// </summary>
    class function FixedDiv_fast(const ADividend, ADivisor: fixed_t): fixed_t; static;
    /// <summary>
    ///   The division in floating point, rounded and saturated
    /// </summary>
    class function FixedDivEx(const ADividend, ADivisor: fixed_t): fixed_t; static;
    /// <summary>
    ///   The bare division, (ADividend shl 16) / ADivisor
    /// </summary>
    class function FixedDiv2(const ADividend, ADivisor: fixed_t): fixed_t; register; static;
    /// <summary>
    ///   The integer part of a 16.16 number
    /// </summary>
    class function FixedInt(const AValue: integer): integer; static;
    /// <summary>
    ///   The fixed point number nearest to AValue
    /// </summary>
    class function FloatToFixed(const AValue: float): fixed_t; static;
    /// <summary>
    ///   The fixed point number nearest to AValue
    /// </summary>
    class function DoubleToFixed(const AValue: double): fixed_t; static;
    /// <summary>
    ///   The fixed point number nearest to AValue
    /// </summary>
    class function ExtendedToFixed(const AValue: extended): fixed_t; static;
    /// <summary>
    ///   The fixed point number as a float
    /// </summary>
    class function FixedToFloat(const AValue: fixed_t): float; static;
    /// <summary>
    ///   The fixed point number as a double
    /// </summary>
    class function FixedToDouble(const AValue: fixed_t): double; static;
    /// <summary>
    ///   The fixed point number as an extended
    /// </summary>
    class function FixedToExtended(const AValue: fixed_t): extended; static;
    /// <summary>
    ///   The integer part of FixedMul
    /// </summary>
    class function FixedInt_FixedMul(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   The square root of a 16.16 number
    /// </summary>
    class function FixedSqrt(const AValue: fixed_t): fixed_t; static;
    /// <summary>
    ///   The integer part of a 16.16 number held in 64 bits
    /// </summary>
    class function FixedInt64(const AValue: fixed64_t): integer; static;
    /// <summary>
    ///   The product of two 16.16 numbers held in 64 bits
    /// </summary>
    class function FixedMul64(const ALeft, ARight: fixed64_t): fixed64_t; static;
    /// <summary>
    ///   The product of two 16.16 numbers held in floating point
    /// </summary>
    class function FloatMul(const ALeft, ARight: fixedfloat_t): fixedfloat_t; static;
    /// <summary>
    ///   ADividend mod ADivisor, in 0 .. ADivisor - 1
    /// </summary>
    class function FixedMod(const ADividend, ADivisor: fixed_t): fixed_t; static;
  end;


implementation

uses
  doomtype,
  DelphiDoom.MathCore.FixedMath;

//==============================================================================
//
// FixedMul
//
//==============================================================================
class function TEngineFixedRoutines.FixedMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.Mul(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulShl3
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulShl3(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl3(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulShl4
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulShl4(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl4(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulShl5
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulShl5(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl5(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulShl8
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulShl8(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl8(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulShl10
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulShl10(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl10(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulShl14
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulShl14(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl14(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulDiv8
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulDiv8(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulDiv8(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulDiv16
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulDiv16(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulDiv16(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulDiv256
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulDiv256(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulDiv256(ALeft, ARight);
end;

//==============================================================================
//
// FixedMulEx
//
//==============================================================================
class function TEngineFixedRoutines.FixedMulEx(const ALeft, ARight: fixed_t): fixed_t;
begin
{$IFDEF CPUX86}
  result := Round(ALeft / FRACUNIT * ARight);
{$ELSE}
  // the same number as the 32 bit FPU (issue #40)
  result := TFixedMath.MulRounded(ALeft, ARight);
{$ENDIF}
end;

//==============================================================================
//
// FixedMul88
//
//==============================================================================
class function TEngineFixedRoutines.FixedMul88(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.Mul88(ALeft, ARight);
end;

//==============================================================================
//
// FixedMul8
//
//==============================================================================
class function TEngineFixedRoutines.FixedMul8(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.Mul8(ALeft, ARight);
end;

//==============================================================================
//
// FixedIntMul
//
//==============================================================================
class function TEngineFixedRoutines.FixedIntMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulByInteger(ALeft, ARight);
end;

//==============================================================================
//
// IntFixedMul
//
//==============================================================================
class function TEngineFixedRoutines.IntFixedMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.IntegerMul(ALeft, ARight);
end;

//==============================================================================
//
// FixedDiv
//
//==============================================================================
class function TEngineFixedRoutines.FixedDiv(const ADividend, ADivisor: fixed_t): fixed_t;
begin
  if _SHR14(abs(ADividend)) >= abs(ADivisor) then
  begin
    if ADividend xor ADivisor < 0 then
      result := MININT
    else
      result := MAXINT;
  end
  else
    result := TEngineFixedRoutines.FixedDiv2(ADividend, ADivisor);
end;

//==============================================================================
//
// FixedDivLW
//
//==============================================================================
class function TEngineFixedRoutines.FixedDivLW(const ADividend, ADivisor: LongWord): LongWord;
begin
  result := TFixedMath.DivideUnsigned(ADividend, ADivisor);
end;

//==============================================================================
//
// FixedDiv_fast
//
//==============================================================================
class function TEngineFixedRoutines.FixedDiv_fast(const ADividend, ADivisor: fixed_t): fixed_t;
begin
  result := TFixedMath.DivideFast(ADividend, ADivisor);
end;

//==============================================================================
//
// FixedDivEx
//
//==============================================================================
class function TEngineFixedRoutines.FixedDivEx(const ADividend, ADivisor: fixed_t): fixed_t;
var
  LQuotient: Double;
begin
  if ADivisor = 0 then
  begin
    if ADividend < 0 then
      result := MININT
    else
      result := MAXINT;
  end
  else
  begin
{$IFNDEF CPUX86}
    // the same number as the 32 bit FPU, which rounds the quotient to 64 bits and then to 53 (issue #40):
    // the sprites and the lights take their scales from here
    result := TFixedMath.DivideEx(ADividend, ADivisor);
    exit;
{$ENDIF}
    LQuotient := (ADividend / ADivisor) * FRACUNIT;
    if LQuotient < MININT + 1 then
      result := MININT
    else if LQuotient > MAXINT - 1 then
      result := MAXINT
    else
    begin
      // http://stereopsis.com/sree/fpu2006.html - Fast round double
      LQuotient := LQuotient + 6755399441055744.0;
      result := PInteger(@LQuotient)^;
    end;
  end;
end;

//==============================================================================
//
// FixedDiv2
//
//==============================================================================
class function TEngineFixedRoutines.FixedDiv2(const ADividend, ADivisor: fixed_t): fixed_t; register;
begin
  result := TFixedMath.DivideRaw(ADividend, ADivisor);
end;

//==============================================================================
//
// FixedInt
//
//==============================================================================
class function TEngineFixedRoutines.FixedInt(const AValue: integer): integer;
begin
  result := TFixedMath.ToInteger(AValue);
end;

//==============================================================================
//
// FloatToFixed
//
//==============================================================================
class function TEngineFixedRoutines.FloatToFixed(const AValue: float): fixed_t;
begin
  result := Round(AValue * FRACUNIT);
end;

//==============================================================================
//
// DoubleToFixed
//
//==============================================================================
class function TEngineFixedRoutines.DoubleToFixed(const AValue: double): fixed_t;
begin
  result := Round(AValue * FRACUNIT);
end;

//==============================================================================
//
// ExtendedToFixed
//
//==============================================================================
class function TEngineFixedRoutines.ExtendedToFixed(const AValue: extended): fixed_t;
begin
  result := Round(AValue * FRACUNIT);
end;

//==============================================================================
//
// FixedToFloat
//
//==============================================================================
class function TEngineFixedRoutines.FixedToFloat(const AValue: fixed_t): float;
begin
  result := AValue / FRACUNIT;
end;

//==============================================================================
//
// FixedToDouble
//
//==============================================================================
class function TEngineFixedRoutines.FixedToDouble(const AValue: fixed_t): double;
begin
  result := AValue / FRACUNIT;
end;

//==============================================================================
//
// FixedToExtended
//
//==============================================================================
class function TEngineFixedRoutines.FixedToExtended(const AValue: fixed_t): extended;
begin
  result := AValue / FRACUNIT;
end;

//==============================================================================
//
// FixedInt_FixedMul
//
//==============================================================================
class function TEngineFixedRoutines.FixedInt_FixedMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.IntegerOfMul(ALeft, ARight);
end;

//==============================================================================
//
// FixedSqrt
//
//==============================================================================
class function TEngineFixedRoutines.FixedSqrt(const AValue: fixed_t): fixed_t;
begin
  Result := Round(Sqrt(AValue / FRACUNIT) * FRACUNIT);
end;

//==============================================================================
//
// FixedInt64
// JVAL: This is 30 times faster than using  result := x div FRACUNIT;
//
//==============================================================================
class function TEngineFixedRoutines.FixedInt64(const AValue: fixed64_t): integer;
var
  LNegated: fixed64_t;
begin
  if AValue < 0 then
  begin
    LNegated := -AValue;
    result := -PInteger(NativeInt(@LNegated) + 2)^;
  end
  else
    result := PInteger(NativeInt(@AValue) + 2)^;
end;

//==============================================================================
//
// FixedMul64
//
//==============================================================================
class function TEngineFixedRoutines.FixedMul64(const ALeft, ARight: fixed64_t): fixed64_t;
begin
{$IFDEF CPUX86}
  result := Round(ALeft / FRACUNIT * ARight);
{$ELSE}
  result := TFixedMath.Mul64(ALeft, ARight);
{$ENDIF}
end;

//==============================================================================
//
// FloatMul
//
//==============================================================================
class function TEngineFixedRoutines.FloatMul(const ALeft, ARight: fixedfloat_t): fixedfloat_t;
begin
  result := ALeft / FRACUNIT * ARight;
end;

// CPhipps -
// FixedMod - returns a % b, guaranteeing 0<=a<b
// (notice that the C standard for % does not guarantee this)
//
//==============================================================================
class function TEngineFixedRoutines.FixedMod(const ADividend, ADivisor: fixed_t): fixed_t;
begin
  if ADivisor and (ADivisor - 1) <> 0 then
  begin
    result := ADividend mod ADivisor;
    if result < 0 then
      result := result + ADivisor;
  end
  else
    result := ADividend and (ADivisor - 1);
end;

end.

