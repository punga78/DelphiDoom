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
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//  Script functions library for DD_MODELs
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit mdl_script_functions;

{$I Doom32.inc}

interface

// --------------------------- general -----------------------------------------

type
  TDynamicIntegerArray = array of Integer;
  TDynamicInt64Array = array of Int64;
  TDynamicLongWordArray = array of Cardinal;
  TDynamicSingleArray = array of single;
  TDynamicDoubleArray = array of double;
  TDynamicExtendedArray = array of extended;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TModelScriptFunctionRoutines = class sealed
  public
    /// <summary>Script Write: prints a text</summary>
    class procedure MDLS_Write(const AParm: string); static;
    /// <summary>Script WriteFmt: prints a formatted text</summary>
    class procedure MDLS_WriteFmt(const AFmt: string; const AArgs: array of const); static;
    /// <summary>Script Writeln: prints a line</summary>
    class procedure MDLS_Writeln(const AParm: string); static;
    /// <summary>Script WritelnFmt: prints a formatted line</summary>
    class procedure MDLS_WritelnFmt(const AFmt: string; const AArgs: array of const); static;
    /// <summary>Script BreakPoint: breaks into the debugger</summary>
    class procedure MDLS_BreakPoint(const AMsg: string); static;
    /// <summary>Script Tan: tangent of an angle in radians</summary>
    class function MDLS_Tan(const AParm: Extended): Extended; static;
    /// <summary>Script Sin360: sine of an angle in degrees</summary>
    class function MDLS_Sin360(const AParm: Extended): Extended; static;
    /// <summary>Script Cos360: cosine of an angle in degrees</summary>
    class function MDLS_Cos360(const AParm: Extended): Extended; static;
    /// <summary>Script Tan360: tangent of an angle in degrees</summary>
    class function MDLS_Tan360(const AParm: Extended): Extended; static;
    /// <summary>Script Format: formats a text</summary>
    class function MDLS_Format(const AFmt: string; const AArgs: array of const): string; static;
    /// <summary>Script IFI: one of two integers by a condition</summary>
    class function MDLS_IFI(const ACondition: boolean; const AIftrue, AIffalse: Int64): Int64; static;
    /// <summary>Script IFF: one of two numbers by a condition</summary>
    class function MDLS_IFF(const ACondition: boolean; const AIftrue, AIffalse: Extended): Extended; static;
    /// <summary>Script IFS: one of two texts by a condition</summary>
    class function MDLS_IFS(const ACondition: boolean; const AIftrue, AIffalse: string): string; static;
    /// <summary>Script Odd: true for an odd number</summary>
    class function MDLS_Odd(const AX: integer): boolean; static;
    /// <summary>Script Even: true for an even number</summary>
    class function MDLS_Even(const AX: integer): boolean; static;
    /// <summary>Script MergeIntegerArrays: two integer arrays one after the other</summary>
    class function MDLS_MergeIntegerArrays(const A1, A2: TDynamicIntegerArray): TDynamicIntegerArray; static;
    /// <summary>Script MergeInt64Arrays: two int64 arrays one after the other</summary>
    class function MDLS_MergeInt64Arrays(const A1, A2: TDynamicInt64Array): TDynamicInt64Array; static;
    /// <summary>Script MergeLongWordArrays: two longword arrays one after the other</summary>
    class function MDLS_MergeLongWordArrays(const A1, A2: TDynamicLongWordArray): TDynamicLongWordArray; static;
    /// <summary>Script MergeSingleArrays: two single arrays one after the other</summary>
    class function MDLS_MergeSingleArrays(const A1, A2: TDynamicSingleArray): TDynamicSingleArray; static;
    /// <summary>Script MergeDoubleArrays: two double arrays one after the other</summary>
    class function MDLS_MergeDoubleArrays(const A1, A2: TDynamicDoubleArray): TDynamicDoubleArray; static;
    /// <summary>Script MergeExtendedArrays: two extended arrays one after the other</summary>
    class function MDLS_MergeExtendedArrays(const A1, A2: TDynamicExtendedArray): TDynamicExtendedArray; static;
    /// <summary>Script IsPrime: true for a prime number</summary>
    class function MDLS_IsPrime(const AN: Int64): Boolean; static;
    /// <summary>Script IsIntegerInRange: true if an integer is between two values</summary>
    class function MDLS_IsIntegerInRange(const ATest, AF1, AF2: integer): boolean; static;
    /// <summary>Script IsLongWordInRange: true if a longword is between two values</summary>
    class function MDLS_IsLongWordInRange(const ATest, AF1, AF2: Cardinal): boolean; static;
    /// <summary>Script IsFloatInRange: true if a single is between two values</summary>
    class function MDLS_IsFloatInRange(const ATest, AF1, AF2: single): boolean; static;
    /// <summary>Script IsDoubleInRange: true if a double is between two values</summary>
    class function MDLS_IsDoubleInRange(const ATest, AF1, AF2: double): boolean; static;
    /// <summary>Script IsExtendedInRange: true if an extended is between two values</summary>
    class function MDLS_IsExtendedInRange(const ATest, AF1, AF2: Extended): boolean; static;
    /// <summary>Script Sqr: square</summary>
    class function MDLS_Sqr(const AX: Extended): Extended; static;
    /// <summary>Script Sqrt: square root</summary>
    class function MDLS_Sqrt(const AX: Extended): Extended; static;
    /// <summary>Script Cube: third power</summary>
    class function MDLS_Cube(const AX: Extended): Extended; static;
    /// <summary>Script ArcCos: inverse cosine</summary>
    class function MDLS_ArcCos(const AX: Extended): Extended; static;
    /// <summary>Script ArcSin: inverse sine</summary>
    class function MDLS_ArcSin(const AX: Extended): Extended; static;
    /// <summary>Script ArcTan2: angle of a point</summary>
    class function MDLS_ArcTan2(const AY, AX: Extended): Extended; static;
    /// <summary>Script SinCosE: sine and cosine as extended</summary>
    class procedure MDLS_SinCosE(const ATheta: Extended; var AString, AC: Extended); static;
    /// <summary>Script SinCosD: sine and cosine as double</summary>
    class procedure MDLS_SinCosD(const ATheta: Extended; var AString, AC: Double); static;
    /// <summary>Script SinCosF: sine and cosine as single</summary>
    class procedure MDLS_SinCosF(const ATheta: Extended; var AString, AC: Single); static;
    /// <summary>Script Cosh: hyperbolic cosine</summary>
    class function MDLS_Cosh(const AX: Extended): Extended; static;
    /// <summary>Script Sinh: hyperbolic sine</summary>
    class function MDLS_Sinh(const AX: Extended): Extended; static;
    /// <summary>Script Tanh: hyperbolic tangent</summary>
    class function MDLS_Tanh(const AX: Extended): Extended; static;
    /// <summary>Script ArcCosh: inverse hyperbolic cosine</summary>
    class function MDLS_ArcCosh(const AX: Extended): Extended; static;
    /// <summary>Script ArcSinh: inverse hyperbolic sine</summary>
    class function MDLS_ArcSinh(const AX: Extended): Extended; static;
    /// <summary>Script ArcTanh: inverse hyperbolic tangent</summary>
    class function MDLS_ArcTanh(const AX: Extended): Extended; static;
    /// <summary>Script Log10: base ten logarithm</summary>
    class function MDLS_Log10(const AX: Extended): Extended; static;
    /// <summary>Script Log2: base two logarithm</summary>
    class function MDLS_Log2(const AX: Extended): Extended; static;
    /// <summary>Script Ln: natural logarithm</summary>
    class function MDLS_Ln(const AX: Extended): Extended; static;
    /// <summary>Script LogN: logarithm in any base</summary>
    class function MDLS_LogN(const ABase, AX: Extended): Extended; static;
    /// <summary>Script IntPower: power with an integer exponent</summary>
    class function MDLS_IntPower(const ABase: Extended; const AExponent: Integer): Extended; static;
    /// <summary>Script Power: power</summary>
    class function MDLS_Power(const ABase, AExponent: Extended): Extended; static;
    /// <summary>Script Ceil: rounding up</summary>
    class function MDLS_Ceil(const AX: Extended): Integer; static;
    /// <summary>Script Floor: rounding down</summary>
    class function MDLS_Floor(const AX: Extended): Integer; static;
  end;


implementation

uses
  d_delphi,
  SysUtils,
  Math;

//==============================================================================
//
// MDLS_Write
//
//==============================================================================
class procedure TModelScriptFunctionRoutines.MDLS_Write(const AParm: string);
begin
  TConsolePrinter.Printf(AParm);
end;

//==============================================================================
//
// MDLS_WriteFmt
//
//==============================================================================
class procedure TModelScriptFunctionRoutines.MDLS_WriteFmt(const AFmt: string; const AArgs: array of const);
begin
  MDLS_Write(MDLS_Format(AFmt, AArgs));
end;

//==============================================================================
//
// MDLS_Writeln
//
//==============================================================================
class procedure TModelScriptFunctionRoutines.MDLS_Writeln(const AParm: string);
begin
  TConsolePrinter.Printf(AParm + #13#10);
end;

//==============================================================================
//
// MDLS_WritelnFmt
//
//==============================================================================
class procedure TModelScriptFunctionRoutines.MDLS_WritelnFmt(const AFmt: string; const AArgs: array of const);
begin
  MDLS_Writeln(MDLS_Format(AFmt, AArgs));
end;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TModelScriptFunctionData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      bpmsg: string = '';
  end;

//==============================================================================
// MDLS_BreakPoint
//
// Actually for debuging the engine, not script
//
//==============================================================================
class procedure TModelScriptFunctionRoutines.MDLS_BreakPoint(const AMsg: string);
begin
  TModelScriptFunctionData.bpmsg := AMsg;
end;

//==============================================================================
//
// MDLS_Tan
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Tan(const AParm: Extended): Extended;
begin
  Result := tan(AParm);
end;

//==============================================================================
//
// MDLS_Sin360
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Sin360(const AParm: Extended): Extended;
begin
  Result := sin(AParm / 360 * 2 * pi);
end;

//==============================================================================
//
// MDLS_Cos360
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Cos360(const AParm: Extended): Extended;
begin
  Result := cos(AParm / 360 * 2 * pi);
end;

//==============================================================================
//
// MDLS_Tan360
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Tan360(const AParm: Extended): Extended;
begin
  Result := tan(AParm / 360 * 2 * pi);
end;

//==============================================================================
//
// MDLS_Format
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Format(const AFmt: string; const AArgs: array of const): string;
begin
  try
    Result := Format(AFmt, AArgs);
  except
    Result := AFmt;
  end;
end;

//==============================================================================
//
// MDLS_IFI
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IFI(const ACondition: boolean; const AIftrue, AIffalse: Int64): Int64;
begin
  if ACondition then
    Result := AIftrue
  else
    Result := AIffalse;
end;

//==============================================================================
//
// MDLS_IFF
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IFF(const ACondition: boolean; const AIftrue, AIffalse: Extended): Extended;
begin
  if ACondition then
    Result := AIftrue
  else
    Result := AIffalse;
end;

//==============================================================================
//
// MDLS_IFS
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IFS(const ACondition: boolean; const AIftrue, AIffalse: string): string;
begin
  if ACondition then
    Result := AIftrue
  else
    Result := AIffalse;
end;

//==============================================================================
//
// MDLS_Odd
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Odd(const AX: integer): boolean;
begin
  Result := Odd(AX);
end;

//==============================================================================
//
// MDLS_Even
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Even(const AX: integer): boolean;
begin
  Result := not Odd(AX);
end;

//==============================================================================
//
// MDLS_MergeIntegerArrays
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_MergeIntegerArrays(const A1, A2: TDynamicIntegerArray): TDynamicIntegerArray;
var
  LL1, LL2: integer;
  LI: integer;
begin
  LL1 := Length(A1);
  LL2 := Length(A2);
  SetLength(Result, LL1 + LL2);
  for LI := 0 to LL1 - 1 do
    Result[LI] := A1[LI];
  for LI := 0 to LL2 - 1 do
    Result[LL1 + LI] := A2[LI];
end;

//==============================================================================
//
// MDLS_MergeInt64Arrays
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_MergeInt64Arrays(const A1, A2: TDynamicInt64Array): TDynamicInt64Array;
var
  LL1, LL2: integer;
  LI: integer;
begin
  LL1 := Length(A1);
  LL2 := Length(A2);
  SetLength(Result, LL1 + LL2);
  for LI := 0 to LL1 - 1 do
    Result[LI] := A1[LI];
  for LI := 0 to LL2 - 1 do
    Result[LL1 + LI] := A2[LI];
end;

//==============================================================================
//
// MDLS_MergeLongWordArrays
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_MergeLongWordArrays(const A1, A2: TDynamicLongWordArray): TDynamicLongWordArray;
var
  LL1, LL2: integer;
  LI: integer;
begin
  LL1 := Length(A1);
  LL2 := Length(A2);
  SetLength(Result, LL1 + LL2);
  for LI := 0 to LL1 - 1 do
    Result[LI] := A1[LI];
  for LI := 0 to LL2 - 1 do
    Result[LL1 + LI] := A2[LI];
end;

//==============================================================================
//
// MDLS_MergeSingleArrays
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_MergeSingleArrays(const A1, A2: TDynamicSingleArray): TDynamicSingleArray;
var
  LL1, LL2: integer;
  LI: integer;
begin
  LL1 := Length(A1);
  LL2 := Length(A2);
  SetLength(Result, LL1 + LL2);
  for LI := 0 to LL1 - 1 do
    Result[LI] := A1[LI];
  for LI := 0 to LL2 - 1 do
    Result[LL1 + LI] := A2[LI];
end;

//==============================================================================
//
// MDLS_MergeDoubleArrays
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_MergeDoubleArrays(const A1, A2: TDynamicDoubleArray): TDynamicDoubleArray;
var
  LL1, LL2: integer;
  LI: integer;
begin
  LL1 := Length(A1);
  LL2 := Length(A2);
  SetLength(Result, LL1 + LL2);
  for LI := 0 to LL1 - 1 do
    Result[LI] := A1[LI];
  for LI := 0 to LL2 - 1 do
    Result[LL1 + LI] := A2[LI];
end;

//==============================================================================
//
// MDLS_MergeExtendedArrays
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_MergeExtendedArrays(const A1, A2: TDynamicExtendedArray): TDynamicExtendedArray;
var
  LL1, LL2: integer;
  LI: integer;
begin
  LL1 := Length(A1);
  LL2 := Length(A2);
  SetLength(Result, LL1 + LL2);
  for LI := 0 to LL1 - 1 do
    Result[LI] := A1[LI];
  for LI := 0 to LL2 - 1 do
    Result[LL1 + LI] := A2[LI];
end;

//==============================================================================
//
// MDLS_IsPrime
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IsPrime(const AN: Int64): Boolean;
var
  LTest, LK: Int64;
  LEe: Extended;
begin
  if AN <= 3 then
    Result := AN > 1
  else if ((AN mod 2) = 0) or ((AN mod 3) = 0) then
    Result := False
  else
  begin
    Result := True;
    LEe := AN;
    LK := Trunc(Sqrt(LEe));
    LTest := 5;
    while LTest <= LK do
    begin
      if ((AN mod LTest) = 0) or ((AN mod (LTest + 2)) = 0) then
      begin
        Result := False;
        break; // jump out of the for loop
      end;
      LTest := LTest + 6;
    end;
  end;
end;

//==============================================================================
//
// MDLS_IsIntegerInRange
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IsIntegerInRange(const ATest, AF1, AF2: integer): boolean;
begin
  if AF1 < AF2 then
    result := (ATest >= AF1) and (ATest <= AF2)
  else
    result := (ATest >= AF2) and (ATest <= AF1)
end;

//==============================================================================
//
// MDLS_IsLongWordInRange
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IsLongWordInRange(const ATest, AF1, AF2: Cardinal): boolean;
begin
  if AF1 < AF2 then
    result := (ATest >= AF1) and (ATest <= AF2)
  else
    result := (ATest >= AF2) and (ATest <= AF1)
end;

//==============================================================================
//
// MDLS_IsFloatInRange
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IsFloatInRange(const ATest, AF1, AF2: single): boolean;
begin
  if AF1 < AF2 then
    result := (ATest >= AF1) and (ATest <= AF2)
  else
    result := (ATest >= AF2) and (ATest <= AF1)
end;

//==============================================================================
//
// MDLS_IsDoubleInRange
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IsDoubleInRange(const ATest, AF1, AF2: double): boolean;
begin
  if AF1 < AF2 then
    result := (ATest >= AF1) and (ATest <= AF2)
  else
    result := (ATest >= AF2) and (ATest <= AF1)
end;

//==============================================================================
//
// MDLS_IsExtendedInRange
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IsExtendedInRange(const ATest, AF1, AF2: Extended): boolean;
begin
  if AF1 < AF2 then
    result := (ATest >= AF1) and (ATest <= AF2)
  else
    result := (ATest >= AF2) and (ATest <= AF1)
end;

//==============================================================================
//
// MDLS_Sqr
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Sqr(const AX: Extended): Extended;
begin
  Result := AX * AX;
end;

//==============================================================================
//
// MDLS_Sqrt
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Sqrt(const AX: Extended): Extended;
begin
  Result := Sqrt(AX);
end;

//==============================================================================
//
// MDLS_Cube
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Cube(const AX: Extended): Extended;
begin
  Result := AX * AX * AX;
end;

//==============================================================================
//
// MDLS_ArcCos
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_ArcCos(const AX: Extended): Extended;
begin
  Result := ArcCos(AX);
end;

//==============================================================================
//
// MDLS_ArcSin
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_ArcSin(const AX: Extended): Extended;
begin
  Result := ArcSin(AX);
end;

//==============================================================================
//
// MDLS_ArcTan2
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_ArcTan2(const AY, AX: Extended): Extended;
begin
  Result := ArcTan2(AY, AX);
end;

//==============================================================================
//
// MDLS_SinCosE
//
//==============================================================================
class procedure TModelScriptFunctionRoutines.MDLS_SinCosE(const ATheta: Extended; var AString, AC: Extended);
begin
  SinCos(ATheta, AString, AC);
end;

//==============================================================================
//
// MDLS_SinCosD
//
//==============================================================================
class procedure TModelScriptFunctionRoutines.MDLS_SinCosD(const ATheta: Extended; var AString, AC: Double);
var
  LS1, LC1: Extended;
begin
  SinCos(ATheta, LS1, LC1);
  AString := LS1;
  AC := LC1;
end;

//==============================================================================
//
// MDLS_SinCosF
//
//==============================================================================
class procedure TModelScriptFunctionRoutines.MDLS_SinCosF(const ATheta: Extended; var AString, AC: Single);
var
  LS1, LC1: Extended;
begin
  SinCos(ATheta, LS1, LC1);
  AString := LS1;
  AC := LC1;
end;

//==============================================================================
//
// MDLS_Cosh
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Cosh(const AX: Extended): Extended;
begin
  Result := Cosh(AX);
end;

//==============================================================================
//
// MDLS_Sinh
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Sinh(const AX: Extended): Extended;
begin
  Result := Sinh(AX);
end;

//==============================================================================
//
// MDLS_Tanh
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Tanh(const AX: Extended): Extended;
begin
  Result := Tanh(AX);
end;

//==============================================================================
//
// MDLS_ArcCosh
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_ArcCosh(const AX: Extended): Extended;
begin
  Result := ArcCosh(AX);
end;

//==============================================================================
//
// MDLS_ArcSinh
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_ArcSinh(const AX: Extended): Extended;
begin
  Result := ArcSinh(AX);
end;

//==============================================================================
//
// MDLS_ArcTanh
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_ArcTanh(const AX: Extended): Extended;
begin
  Result := ArcTanh(AX);
end;

//==============================================================================
//
// MDLS_Log10
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Log10(const AX: Extended): Extended;
begin
  Result := Log10(AX);
end;

//==============================================================================
//
// MDLS_Log2
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Log2(const AX: Extended): Extended;
begin
  Result := Log2(AX);
end;

//==============================================================================
//
// MDLS_Ln
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Ln(const AX: Extended): Extended;
begin
  Result := Ln(AX);
end;

//==============================================================================
//
// MDLS_LogN
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_LogN(const ABase, AX: Extended): Extended;
begin
  Result := LogN(ABase, AX);
end;

//==============================================================================
//
// MDLS_IntPower
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_IntPower(const ABase: Extended; const AExponent: Integer): Extended;
begin
  Result := IntPower(ABase, AExponent);
end;

//==============================================================================
//
// MDLS_Power
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Power(const ABase, AExponent: Extended): Extended;
begin
  Result := Power(ABase, AExponent);
end;

//==============================================================================
//
// MDLS_Ceil
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Ceil(const AX: Extended): Integer;
begin
  Result := Ceil(AX);
end;

//==============================================================================
//
// MDLS_Floor
//
//==============================================================================
class function TModelScriptFunctionRoutines.MDLS_Floor(const AX: Extended): Integer;
begin
  Result := Floor(AX);
end;

end.

