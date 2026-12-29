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
//  DD_PASCAL_FIXED (issue #276, given only to measure: Tools\Compila-Interbloccato.ps1 -Define): at Win32 the
//  divisions, FixedMulDiv8/16/256 and FixedInt are Pascal instead of asm, with the same results and the same
//  exceptions (Tests\DelphiDoom.Tests.AsmParity); without it the code is the one of before, byte for byte.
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
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   FixedMul shifted left by 3 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl3(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   FixedMul shifted left by 4 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl4(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   FixedMul shifted left by 5 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl5(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   FixedMul shifted left by 8 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl8(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   FixedMul shifted left by 10 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl10(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   FixedMul shifted left by 14 (wraps around in 32 bits)
    /// </summary>
    class function FixedMulShl14(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   (ALeft * ARight) shr 19
    /// </summary>
    class function FixedMulDiv8(const ALeft, ARight: fixed_t): fixed_t; static;
{$IF DEFINED(CPUX86) AND DEFINED(DD_PASCAL_FIXED)}
      inline;
{$ENDIF}
    /// <summary>
    ///   (ALeft * ARight) shr 20
    /// </summary>
    class function FixedMulDiv16(const ALeft, ARight: fixed_t): fixed_t; static;
{$IF DEFINED(CPUX86) AND DEFINED(DD_PASCAL_FIXED)}
      inline;
{$ENDIF}
    /// <summary>
    ///   (ALeft * ARight) shr 24
    /// </summary>
    class function FixedMulDiv256(const ALeft, ARight: fixed_t): fixed_t; static;
{$IF DEFINED(CPUX86) AND DEFINED(DD_PASCAL_FIXED)}
      inline;
{$ENDIF}
    /// <summary>
    ///   The product rounded to the nearest, halves to the even one
    /// </summary>
    class function FixedMulEx(const ALeft, ARight: fixed_t): fixed_t; static;
    /// <summary>
    ///   (ALeft sar 8) * (ARight sar 8) in fixed point
    /// </summary>
    class function FixedMul88(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   (ALeft sar 8) * ARight in fixed point
    /// </summary>
    class function FixedMul8(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   ALeft * (ARight sar 16): ARight is read as an integer
    /// </summary>
    class function FixedIntMul(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   (ALeft sar 16) * ARight: ALeft is read as an integer
    /// </summary>
    class function IntFixedMul(const ALeft, ARight: fixed_t): fixed_t; static;
{$IFDEF CPUX86}
      inline;
{$ENDIF}
    /// <summary>
    ///   ADividend / ADivisor in fixed point, saturated when the quotient does not fit
    /// </summary>
    class function FixedDiv(const ADividend, ADivisor: fixed_t): fixed_t; static;
    /// <summary>
    ///   The division of the unsigned values, MAXINT when the quotient does not fit
    /// </summary>
    class function FixedDivLW(const ADividend, ADivisor: Cardinal): Cardinal; static;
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
{$IF DEFINED(CPUX86) AND DEFINED(DD_PASCAL_FIXED)}
      inline;
{$ENDIF}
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
{$IFDEF CPUX86}
      inline;
{$ENDIF}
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
  doomtype
{$IF NOT DEFINED(CPUX86) OR DEFINED(DD_PASCAL_FIXED)}
  , DelphiDoom.MathCore.FixedMath
{$ENDIF}
  ;

//==============================================================================
//
// FixedMul
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMul(const ALeft, ARight: fixed_t): fixed_t;
var
  LLow: integer;
begin
  // (ALeft * ARight) shr 16 with three 32 bit imul (issue #266): an Int64 product calls System.__llmul at Win32.
  // ALeft = high * 65536 + LLow, so the result is high * ARight + LLow * high(ARight) + (LLow * low(ARight)) shr 16,
  // all modulo 2^32 (no overflow checks: Doom32.inc)
  LLow := Word(ALeft);
  result := SmallInt(Cardinal(ALeft) shr 16) * ARight + LLow * SmallInt(Cardinal(ARight) shr 16) +
    integer(Cardinal(LLow) * Word(ARight) shr 16);
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.Mul(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulShl3
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMulShl3(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ALeft, ARight) shl 3;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulShl3(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl3(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulShl4
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMulShl4(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ALeft, ARight) shl 4;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulShl4(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl4(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulShl5
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMulShl5(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ALeft, ARight) shl 5;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulShl5(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl5(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulShl8
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMulShl8(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ALeft, ARight) shl 8;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulShl8(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl8(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulShl10
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMulShl10(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ALeft, ARight) shl 10;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulShl10(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl10(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulShl14
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMulShl14(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ALeft, ARight) shl 14;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulShl14(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulShl14(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulDiv8
//
//==============================================================================
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
class function TEngineFixedRoutines.FixedMulDiv8(const ALeft, ARight: fixed_t): fixed_t; assembler;
asm
  imul ARight
  shrd eax, edx, 19
end;
{$ELSEIF DEFINED(CPUX86)}
class function TEngineFixedRoutines.FixedMulDiv8(const ALeft, ARight: fixed_t): fixed_t;
var
  LLeftHigh, LLeftLow, LRightHigh, LRightLow: integer;
  LCrossLeft, LCrossRight: integer;
begin
  // bits 19..50 of the 64 bit product with four 32 bit multiplications (issue #276): an Int64 product calls
  // System.__llmul at Win32. With ALeft = LLeftHigh * 65536 + LLeftLow (the same for ARight), the product shifted by
  // 16 is LLeftHigh * LRightHigh * 65536 + LCrossLeft + LCrossRight, where both cross terms fit in 32 bits; each is
  // shifted by the remaining 3 bits on its own (sar written as shr of the biased value) and the carry of the two
  // remainders is added back. Everything modulo 2^32, as the low 32 bits of shrd
  LLeftHigh := SmallInt(Cardinal(ALeft) shr 16);
  LLeftLow := Word(ALeft);
  LRightHigh := SmallInt(Cardinal(ARight) shr 16);
  LRightLow := Word(ARight);
  LCrossLeft := LLeftHigh * LRightLow;
  LCrossRight := LLeftLow * LRightHigh + integer(Cardinal(LLeftLow) * Cardinal(LRightLow) shr 16);
  result := (LLeftHigh * LRightHigh) shl 13 +
    (integer((Cardinal(LCrossLeft) xor $80000000) shr 3) - integer($80000000 shr 3)) +
    (integer((Cardinal(LCrossRight) xor $80000000) shr 3) - integer($80000000 shr 3)) +
    ((LCrossLeft and 7) + (LCrossRight and 7)) shr 3;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulDiv8(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulDiv8(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulDiv16
//
//==============================================================================
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
class function TEngineFixedRoutines.FixedMulDiv16(const ALeft, ARight: fixed_t): fixed_t; assembler;
asm
  imul ARight
  shrd eax, edx, 20
end;
{$ELSEIF DEFINED(CPUX86)}
class function TEngineFixedRoutines.FixedMulDiv16(const ALeft, ARight: fixed_t): fixed_t;
var
  LLeftHigh, LLeftLow, LRightHigh, LRightLow: integer;
  LCrossLeft, LCrossRight: integer;
begin
  // as FixedMulDiv8, with 4 bits left to shift after the first 16
  LLeftHigh := SmallInt(Cardinal(ALeft) shr 16);
  LLeftLow := Word(ALeft);
  LRightHigh := SmallInt(Cardinal(ARight) shr 16);
  LRightLow := Word(ARight);
  LCrossLeft := LLeftHigh * LRightLow;
  LCrossRight := LLeftLow * LRightHigh + integer(Cardinal(LLeftLow) * Cardinal(LRightLow) shr 16);
  result := (LLeftHigh * LRightHigh) shl 12 +
    (integer((Cardinal(LCrossLeft) xor $80000000) shr 4) - integer($80000000 shr 4)) +
    (integer((Cardinal(LCrossRight) xor $80000000) shr 4) - integer($80000000 shr 4)) +
    ((LCrossLeft and 15) + (LCrossRight and 15)) shr 4;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulDiv16(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulDiv16(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMulDiv256
//
//==============================================================================
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
class function TEngineFixedRoutines.FixedMulDiv256(const ALeft, ARight: fixed_t): fixed_t; assembler;
asm
  imul ARight
  shrd eax, edx, 24
end;
{$ELSEIF DEFINED(CPUX86)}
class function TEngineFixedRoutines.FixedMulDiv256(const ALeft, ARight: fixed_t): fixed_t;
var
  LLeftHigh, LLeftLow, LRightHigh, LRightLow: integer;
  LCrossLeft, LCrossRight: integer;
begin
  // as FixedMulDiv8, with 8 bits left to shift after the first 16
  LLeftHigh := SmallInt(Cardinal(ALeft) shr 16);
  LLeftLow := Word(ALeft);
  LRightHigh := SmallInt(Cardinal(ARight) shr 16);
  LRightLow := Word(ARight);
  LCrossLeft := LLeftHigh * LRightLow;
  LCrossRight := LLeftLow * LRightHigh + integer(Cardinal(LLeftLow) * Cardinal(LRightLow) shr 16);
  result := (LLeftHigh * LRightHigh) shl 8 +
    (integer((Cardinal(LCrossLeft) xor $80000000) shr 8) - integer($80000000 shr 8)) +
    (integer((Cardinal(LCrossRight) xor $80000000) shr 8) - integer($80000000 shr 8)) +
    ((LCrossLeft and 255) + (LCrossRight and 255)) shr 8;
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMulDiv256(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulDiv256(ALeft, ARight);
end;
{$ENDIF}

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
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMul88(const ALeft, ARight: fixed_t): fixed_t;
begin
  // sar 8 of both operands: Delphi has only the logical shr
  result := TEngineFixedRoutines.FixedMul(integer((Cardinal(ALeft) xor $80000000) shr 8) - $800000,
    integer((Cardinal(ARight) xor $80000000) shr 8) - $800000);
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMul88(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.Mul88(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedMul8
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedMul8(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(integer((Cardinal(ALeft) xor $80000000) shr 8) - $800000, ARight);
end;
{$ELSE}
class function TEngineFixedRoutines.FixedMul8(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.Mul8(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedIntMul
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedIntMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(ALeft, SmallInt(Cardinal(ARight) shr 16));
end;
{$ELSE}
class function TEngineFixedRoutines.FixedIntMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.MulByInteger(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// IntFixedMul
//
//==============================================================================
{$IFDEF CPUX86}
class function TEngineFixedRoutines.IntFixedMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TEngineFixedRoutines.FixedMul(SmallInt(Cardinal(ALeft) shr 16), ARight);
end;
{$ELSE}
class function TEngineFixedRoutines.IntFixedMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.IntegerMul(ALeft, ARight);
end;
{$ENDIF}

//==============================================================================
//
// FixedDiv
//
//==============================================================================
class function TEngineFixedRoutines.FixedDiv(const ADividend, ADivisor: fixed_t): fixed_t;
begin
  if TDelphiRoutines._SHR14(abs(ADividend)) >= abs(ADivisor) then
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
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
class function TEngineFixedRoutines.FixedDivLW(const ADividend, ADivisor: Cardinal): Cardinal; assembler;
asm
  push ebx
  mov ebx, eax
  shr ebx, $0e
  cmp edx, ebx
  jbe @@retmax
  mov ebx, edx
  cmp ebx, 0
  jne @@loop1
@@retmax:
  mov eax, MAXINT
  jmp @@exit
@@loop1:
  mov edx, eax
  sal eax, 16
  sar edx, 16
  idiv ebx
@@exit:
  pop ebx
end;
{$ELSEIF DEFINED(CPUX86)}
class function TEngineFixedRoutines.FixedDivLW(const ADividend, ADivisor: Cardinal): Cardinal;
begin
  // the processor divides the values as signed ones, as FixedDiv2
  if (ADivisor <= ADividend shr 14) or (ADivisor = 0) then
    result := MAXINT
  else if Cardinal(integer(ADividend) + $8000) < $10000 then
    result := Cardinal((integer(ADividend) shl 16) div integer(ADivisor))
  else
    result := Cardinal(TFixedMath.DivideRaw(integer(ADividend), integer(ADivisor)));
end;
{$ELSE}
class function TEngineFixedRoutines.FixedDivLW(const ADividend, ADivisor: Cardinal): Cardinal;
begin
  result := TFixedMath.DivideUnsigned(ADividend, ADivisor);
end;
{$ENDIF}

//==============================================================================
//
// FixedDiv_fast
//
//==============================================================================
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
class function TEngineFixedRoutines.FixedDiv_fast(const ADividend, ADivisor: fixed_t): fixed_t; assembler;
asm
  push ebx
  mov ebx, ADivisor
  cmp ebx, 0
  jne @@loop1
  mov eax, MAXINT
  jmp @@exit
@@loop1:
  mov ebx, ADivisor
  mov eax, ADividend
  mov edx, eax
  sal eax, 16
  sar edx, 16
  idiv ebx
@@exit:
  pop ebx
end;
{$ELSEIF DEFINED(CPUX86)}
class function TEngineFixedRoutines.FixedDiv_fast(const ADividend, ADivisor: fixed_t): fixed_t;
begin
  if ADivisor = 0 then
    result := MAXINT
  else if Cardinal(ADividend + $8000) < $10000 then
    result := (ADividend shl 16) div ADivisor
  else
    result := TFixedMath.DivideRaw(ADividend, ADivisor);
end;
{$ELSE}
class function TEngineFixedRoutines.FixedDiv_fast(const ADividend, ADivisor: fixed_t): fixed_t;
begin
  result := TFixedMath.DivideFast(ADividend, ADivisor);
end;
{$ENDIF}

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
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
class function TEngineFixedRoutines.FixedDiv2(const ADividend, ADivisor: fixed_t): fixed_t;  register; assembler;
asm
  push ebx
  mov ebx, ADivisor
  mov edx, eax
  sal eax, 16
  sar edx, 16
  idiv ebx
  pop ebx
end;
{$ELSEIF DEFINED(CPUX86)}
class function TEngineFixedRoutines.FixedDiv2(const ADividend, ADivisor: fixed_t): fixed_t; register;
begin
  // a dividend in -32768..32767 shifted by 16 fits in 32 bits: one 32 bit idiv gives the quotient of the 64 bit one
  // (truncated towards zero) and raises in the same cases (zero divisor, MININT div -1). The other dividends take the
  // Int64 division (System.__lldiv at Win32), which raises EMathCoreException where idiv raised
  if Cardinal(ADividend + $8000) < $10000 then
    result := (ADividend shl 16) div ADivisor
  else
    result := TFixedMath.DivideRaw(ADividend, ADivisor);
end;
{$ELSE}
class function TEngineFixedRoutines.FixedDiv2(const ADividend, ADivisor: fixed_t): fixed_t; register;
begin
  result := TFixedMath.DivideRaw(ADividend, ADivisor);
end;
{$ENDIF}

//==============================================================================
//
// FixedInt
//
//==============================================================================
{$IF DEFINED(CPUX86) AND NOT DEFINED(DD_PASCAL_FIXED)}
class function TEngineFixedRoutines.FixedInt(const AValue: integer): integer; assembler;
asm
  sar eax, FRACBITS
end;
{$ELSEIF DEFINED(CPUX86)}
class function TEngineFixedRoutines.FixedInt(const AValue: integer): integer;
begin
  // sar 16: the high half read as a signed 16 bit number
  result := SmallInt(Cardinal(AValue) shr FRACBITS);
end;
{$ELSE}
class function TEngineFixedRoutines.FixedInt(const AValue: integer): integer;
begin
  result := TFixedMath.ToInteger(AValue);
end;
{$ENDIF}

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
{$IFDEF CPUX86}
class function TEngineFixedRoutines.FixedInt_FixedMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := SmallInt(Cardinal(TEngineFixedRoutines.FixedMul(ALeft, ARight)) shr 16);
end;
{$ELSE}
class function TEngineFixedRoutines.FixedInt_FixedMul(const ALeft, ARight: fixed_t): fixed_t;
begin
  result := TFixedMath.IntegerOfMul(ALeft, ARight);
end;
{$ENDIF}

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

