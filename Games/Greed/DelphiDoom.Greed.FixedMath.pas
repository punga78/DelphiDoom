{******************************************************************************}
{                                                                              }
{  DelphiDoom: greed library - the fixed point functions of the original        }
{  Port of xGreed (Jim Valavanis), r_public.pas and g_delphi.pas                  }
{                                                                              }
{  xGreed (Jim Valavanis) and Raven 3D engine (c) 1996 Softdisk Publishing:    }
{  the user declares this port GPL v2 or later; the right on the parts         }
{  derived from the Softdisk code is not verified (docs\LICENZE.md)            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Greed.FixedMath;  // stile-ok: S03 le unit di Greed non hanno un include di progetto

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.MathCore.FixedMath;

type
  /// <summary>
  ///   FIXEDMUL, FIXEDMUL1, FIXEDADD, FIXEDMUL64, FIXEDDIV and the shifts of xGreed in pure Pascal (the
  ///   original FIXEDMUL, FIXEDDIV2, _SHL and _SHR are asm). The arithmetic is the one of Framework\Matematica\MathCore
  ///   (TFixedMath); the wraparound is wanted, as in the original, so range and overflow checks are off.
  /// </summary>
  TGreedFixedMath = class
  public
    /// <summary>FIXEDMUL: (a * b) shr 16 on 64 bits, low 32 bits (the original is imul and shrd)</summary>
    class function Mul(const ALeft, ARight: TFixed): TFixed; static; inline;
    /// <summary>FIXEDMUL1: Round(a / 65536 * b), halves to even, saturated to the 32 bit range</summary>
    class function MulSaturated(const ALeft, ARight: TFixed): TFixed; static;
    /// <summary>FIXEDADD: the sum saturated to the 32 bit range</summary>
    class function AddSaturated(const ALeft, ARight: TFixed): TFixed; static;
    /// <summary>
    ///   FIXEDMUL64: Round(a / 65536 * b) on 64 bits. When the product fits in 64 bits it is exact (the same
    ///   as the Extended of the original, whose mantissa has 64 bits); beyond, the floating point of the original
    /// </summary>
    class function Mul64(const ALeft, ARight: Int64): Int64; static;
    /// <summary>FIXEDDIV: a / b in 16.16, saturated when the quotient does not fit; a zero divisor raises</summary>
    class function Divide(const ADividend, ADivisor: TFixed): TFixed; static;
    /// <summary>_SHL (arithmetic left shift, count taken modulo 32 as the processor does)</summary>
    class function ShiftLeft(const AValue, ABits: Integer): Integer; static; inline;
    /// <summary>_SHR (arithmetic right shift, count taken modulo 32 as the processor does)</summary>
    class function ShiftRight(const AValue, ABits: Integer): Integer; static; inline;
  end;

implementation

{$IF SizeOf(Extended) <= SizeOf(Double)}
uses
  DelphiDoom.MathCore.SoftExtended;
{$IFEND}

{ TGreedFixedMath }

class function TGreedFixedMath.Mul(const ALeft, ARight: TFixed): TFixed;
begin
  Result := TFixedMath.Mul(ALeft, ARight);
end;

class function TGreedFixedMath.MulSaturated(const ALeft, ARight: TFixed): TFixed;
var
  LValue: Int64;
begin
  // |a * b| < 2^62: the Int64 product is exact, as the 64 bit mantissa of the original
  LValue := TFixedMath.RoundDivide(Int64(ALeft) * ARight, FIXED_ONE);
  if LValue > High(Integer) then
    Result := High(Integer)
  else if LValue < Low(Integer) then
    Result := Low(Integer)
  else
    Result := Integer(LValue);
end;

class function TGreedFixedMath.AddSaturated(const ALeft, ARight: TFixed): TFixed;
var
  LValue: Int64;
begin
  LValue := Int64(ALeft) + ARight;
  if LValue > High(Integer) then
    Result := High(Integer)
  else if LValue < Low(Integer) then
    Result := Low(Integer)
  else
    Result := Integer(LValue);
end;

class function TGreedFixedMath.Mul64(const ALeft, ARight: Int64): Int64;
var
  LAbsA: UInt64;
  LAbsB: UInt64;
begin
  if ALeft < 0 then
    LAbsA := UInt64(-ALeft)
  else
    LAbsA := UInt64(ALeft);
  if ARight < 0 then
    LAbsB := UInt64(-ARight)
  else
    LAbsB := UInt64(ARight);
  if (LAbsA = 0) or (LAbsB = 0) then
    Result := 0
  else if (ALeft <> Low(Int64)) and (ARight <> Low(Int64)) and (LAbsA <= UInt64(High(Int64)) div LAbsB) then
    Result := TFixedMath.RoundDivide(ALeft * ARight, FIXED_ONE)
  else
  begin
    // The product does not fit in 64 bits: the original rounded it twice, to the 64 bits of
    // mantissa of the FPU and then to the integer. Without the Extended of the 32 bit compiler
    // (in the 64 bit build it is a Double, 53 bits) the same two roundings are done in software
{$IF SizeOf(Extended) > SizeOf(Double)}
    Result := TFixedMath.Mul64(ALeft, ARight);
{$ELSE}
    Result := (TSoftExtended.FromInt64(ALeft) / TSoftExtended.FromInt64(FIXED_ONE) *
      TSoftExtended.FromInt64(ARight)).Round;
{$IFEND}
  end;
end;

class function TGreedFixedMath.Divide(const ADividend, ADivisor: TFixed): TFixed;
begin
  // the guard is the original one: the absolute value of the smallest integer stays negative and the shr is
  // logical (TFixedMath.Divide shifts it arithmetically, so it would differ for that value)
  if Integer(Cardinal(TFixedMath.AbsWrap(ADividend)) shr 14) >= TFixedMath.AbsWrap(ADivisor) then
  begin
    if (ADividend xor ADivisor) < 0 then
      Result := FIXED_MIN
    else
      Result := FIXED_MAX;
  end
  else
    Result := TFixedMath.DivideRaw(ADividend, ADivisor);
end;

class function TGreedFixedMath.ShiftLeft(const AValue, ABits: Integer): Integer;
begin
  Result := AValue shl (ABits and 31);
end;

class function TGreedFixedMath.ShiftRight(const AValue, ABits: Integer): Integer;
begin
  Result := TFixedMath.ShiftRight(AValue, ABits and 31);
end;

end.
