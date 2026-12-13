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
//  Pascal Script RTL - system import.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit psi_system;
{$I Doom32.inc}

interface

uses
  DelphiDoom.ScriptHost.System.Intf;

type
  // the same types as the arrays of TScriptSystemFunctions (a dynamic array is the same in memory)
  TDynamicIntegerArray = TArray<Integer>;
  TDynamicInt64Array = TArray<Int64>;
  TDynamicLongWordArray = TArray<LongWord>;
  TDynamicSingleArray = TArray<Single>;
  TDynamicDoubleArray = TArray<Double>;
  TDynamicExtendedArray = TArray<Extended>;

//==============================================================================
//
// PS_LevelTime
//
//==============================================================================
function PS_LevelTime: integer;

//==============================================================================
//
// PS_Write
//
//==============================================================================
procedure PS_Write(const AValue: string);

//==============================================================================
//
// PS_WriteFmt
//
//==============================================================================
procedure PS_WriteFmt(const AFormat: string; const AArguments: array of const);

//==============================================================================
//
// PS_Writeln
//
//==============================================================================
procedure PS_Writeln(const AValue: string);

//==============================================================================
//
// PS_WritelnFmt
//
//==============================================================================
procedure PS_WritelnFmt(const AFormat: string; const AArguments: array of const);

//==============================================================================
//
// PS_OutputDebugString
//
//==============================================================================
procedure PS_OutputDebugString(const AValue: string);

//==============================================================================
//
// PS_OutputDebugStringFmt
//
//==============================================================================
procedure PS_OutputDebugStringFmt(const AFormat: string; const AArguments: array of const);

//==============================================================================
//
// PS_BreakPoint
//
//==============================================================================
procedure PS_BreakPoint(const AMessage: string);

//==============================================================================
//
// PS_FineSine
//
//==============================================================================
function PS_FineSine(const AValue: LongWord): Integer;

//==============================================================================
//
// PS_FineCosine
//
//==============================================================================
function PS_FineCosine(const AValue: LongWord): Integer;

//==============================================================================
//
// PS_FineTangent
//
//==============================================================================
function PS_FineTangent(const AValue: LongWord): Integer;

//==============================================================================
//
// PS_Tan
//
//==============================================================================
function PS_Tan(const AValue: Extended): Extended;

//==============================================================================
//
// PS_Sin360
//
//==============================================================================
function PS_Sin360(const AValue: Extended): Extended;

//==============================================================================
//
// PS_Cos360
//
//==============================================================================
function PS_Cos360(const AValue: Extended): Extended;

//==============================================================================
//
// PS_Tan360
//
//==============================================================================
function PS_Tan360(const AValue: Extended): Extended;

//==============================================================================
//
// PS_Format
//
//==============================================================================
function PS_Format(const AFormat: string; const AArguments: array of const): string;

//==============================================================================
//
// PS_IFI
//
//==============================================================================
function PS_IFI(const ACondition: boolean; const AIfTrue, AIfFalse: Int64): Int64;

//==============================================================================
//
// PS_IFF
//
//==============================================================================
function PS_IFF(const ACondition: boolean; const AIfTrue, AIfFalse: Extended): Extended;

//==============================================================================
//
// PS_IFS
//
//==============================================================================
function PS_IFS(const ACondition: boolean; const AIfTrue, AIfFalse: string): string;

//==============================================================================
//
// PS_Odd
//
//==============================================================================
function PS_Odd(const AValue: integer): boolean;

//==============================================================================
//
// PS_Even
//
//==============================================================================
function PS_Even(const AValue: integer): boolean;

//==============================================================================
//
// PS_MergeIntegerArrays
//
//==============================================================================
function PS_MergeIntegerArrays(const A1, A2: TDynamicIntegerArray): TDynamicIntegerArray;

//==============================================================================
//
// PS_MergeInt64Arrays
//
//==============================================================================
function PS_MergeInt64Arrays(const A1, A2: TDynamicInt64Array): TDynamicInt64Array;

//==============================================================================
//
// PS_MergeLongWordArrays
//
//==============================================================================
function PS_MergeLongWordArrays(const A1, A2: TDynamicLongWordArray): TDynamicLongWordArray;

//==============================================================================
//
// PS_MergeSingleArrays
//
//==============================================================================
function PS_MergeSingleArrays(const A1, A2: TDynamicSingleArray): TDynamicSingleArray;

//==============================================================================
//
// PS_MergeDoubleArrays
//
//==============================================================================
function PS_MergeDoubleArrays(const A1, A2: TDynamicDoubleArray): TDynamicDoubleArray;

//==============================================================================
//
// PS_MergeExtendedArrays
//
//==============================================================================
function PS_MergeExtendedArrays(const A1, A2: TDynamicExtendedArray): TDynamicExtendedArray;

//==============================================================================
//
// PS_IsPrime
//
//==============================================================================
function PS_IsPrime(const ANumber: Int64): Boolean;

//==============================================================================
//
// PS_RandomRange
//
//==============================================================================
function PS_RandomRange(const ALow, AHigh: integer): integer;

//==============================================================================
// PS_ConsoleCommand
//
// --------------------------- CONSOLE -----------------------------------------
//
//==============================================================================
procedure PS_ConsoleCommand(const AValue: string);

//==============================================================================
//
// PS_GetConsoleStr
//
//==============================================================================
function PS_GetConsoleStr(const AName: string): string;

//==============================================================================
//
// PS_SetConsoleStr
//
//==============================================================================
function PS_SetConsoleStr(const AName: string; const AValue: string): boolean;

//==============================================================================
//
// PS_GetConsoleInt
//
//==============================================================================
function PS_GetConsoleInt(const AName: string): integer;

//==============================================================================
//
// PS_SetConsoleInt
//
//==============================================================================
function PS_SetConsoleInt(const AName: string; const AValue: integer): boolean;

//==============================================================================
//
// PS_GetConsoleBool
//
//==============================================================================
function PS_GetConsoleBool(const AName: string): boolean;

//==============================================================================
//
// PS_SetConsoleBool
//
//==============================================================================
function PS_SetConsoleBool(const AName: string; const AValue: boolean): boolean;

//==============================================================================
//
// PS_ConfigureSystem
// The functions of the unit SYSTEM of the scripts, given by the composition root: the
// PS_* routines above are the entries that the interpreter calls and they only forward to it
//
//==============================================================================
procedure PS_ConfigureSystem(const AFunctions: IScriptSystemFunctions);

type
  /// <summary>
  ///   The entries of the unit SYSTEM of the scripts, as static methods with the names of the old free routines (issue
  ///   #266): each one forwards to IScriptSystemFunctions. The old names stay in the interface as one line delegates,
  ///   because the composition root gives their address to the interpreter
  /// </summary>
  TScriptSystemImports = class sealed
  strict private
    class function PS_System: IScriptSystemFunctions; static;
  public
    /// <summary>Gives the functions of the unit SYSTEM (composition root)</summary>
    class procedure PS_ConfigureSystem(const AFunctions: IScriptSystemFunctions); static;
    /// <summary>Script function LevelTime, forwarded to IScriptSystemFunctions</summary>
    class function PS_LevelTime: integer; static;
    /// <summary>Script function Write, forwarded to IScriptSystemFunctions</summary>
    class procedure PS_Write(const AValue: string); static;
    /// <summary>Script function WriteFmt, forwarded to IScriptSystemFunctions</summary>
    class procedure PS_WriteFmt(const AFormat: string; const AArguments: array of const); static;
    /// <summary>Script function Writeln, forwarded to IScriptSystemFunctions</summary>
    class procedure PS_Writeln(const AValue: string); static;
    /// <summary>Script function WritelnFmt, forwarded to IScriptSystemFunctions</summary>
    class procedure PS_WritelnFmt(const AFormat: string; const AArguments: array of const); static;
    /// <summary>Script function OutputDebugString, forwarded to IScriptSystemFunctions</summary>
    class procedure PS_OutputDebugString(const AValue: string); static;
    /// <summary>Script function OutputDebugStringFmt, forwarded to IScriptSystemFunctions</summary>
    class procedure PS_OutputDebugStringFmt(const AFormat: string; const AArguments: array of const); static;
    /// <summary>Script function BreakPoint, forwarded to IScriptSystemFunctions</summary>
    class procedure PS_BreakPoint(const AMessage: string); static;
    /// <summary>Script function FineSine, forwarded to IScriptSystemFunctions</summary>
    class function PS_FineSine(const AValue: LongWord): Integer; static;
    /// <summary>Script function FineCosine, forwarded to IScriptSystemFunctions</summary>
    class function PS_FineCosine(const AValue: LongWord): Integer; static;
    /// <summary>Script function FineTangent, forwarded to IScriptSystemFunctions</summary>
    class function PS_FineTangent(const AValue: LongWord): Integer; static;
    /// <summary>Script function Tan, forwarded to IScriptSystemFunctions</summary>
    class function PS_Tan(const AValue: Extended): Extended; static;
    /// <summary>Script function Sin360, forwarded to IScriptSystemFunctions</summary>
    class function PS_Sin360(const AValue: Extended): Extended; static;
    /// <summary>Script function Cos360, forwarded to IScriptSystemFunctions</summary>
    class function PS_Cos360(const AValue: Extended): Extended; static;
    /// <summary>Script function Tan360, forwarded to IScriptSystemFunctions</summary>
    class function PS_Tan360(const AValue: Extended): Extended; static;
    /// <summary>Script function Format, forwarded to IScriptSystemFunctions</summary>
    class function PS_Format(const AFormat: string; const AArguments: array of const): string; static;
    /// <summary>Script function IFI, forwarded to IScriptSystemFunctions</summary>
    class function PS_IFI(const ACondition: boolean; const AIfTrue, AIfFalse: Int64): Int64; static;
    /// <summary>Script function IFF, forwarded to IScriptSystemFunctions</summary>
    class function PS_IFF(const ACondition: boolean; const AIfTrue, AIfFalse: Extended): Extended; static;
    /// <summary>Script function IFS, forwarded to IScriptSystemFunctions</summary>
    class function PS_IFS(const ACondition: boolean; const AIfTrue, AIfFalse: string): string; static;
    /// <summary>Script function Odd, forwarded to IScriptSystemFunctions</summary>
    class function PS_Odd(const AValue: integer): boolean; static;
    /// <summary>Script function Even, forwarded to IScriptSystemFunctions</summary>
    class function PS_Even(const AValue: integer): boolean; static;
    /// <summary>Script function MergeIntegerArrays, forwarded to IScriptSystemFunctions</summary>
    class function PS_MergeIntegerArrays(const A1, A2: TDynamicIntegerArray): TDynamicIntegerArray; static;
    /// <summary>Script function MergeInt64Arrays, forwarded to IScriptSystemFunctions</summary>
    class function PS_MergeInt64Arrays(const A1, A2: TDynamicInt64Array): TDynamicInt64Array; static;
    /// <summary>Script function MergeLongWordArrays, forwarded to IScriptSystemFunctions</summary>
    class function PS_MergeLongWordArrays(const A1, A2: TDynamicLongWordArray): TDynamicLongWordArray; static;
    /// <summary>Script function MergeSingleArrays, forwarded to IScriptSystemFunctions</summary>
    class function PS_MergeSingleArrays(const A1, A2: TDynamicSingleArray): TDynamicSingleArray; static;
    /// <summary>Script function MergeDoubleArrays, forwarded to IScriptSystemFunctions</summary>
    class function PS_MergeDoubleArrays(const A1, A2: TDynamicDoubleArray): TDynamicDoubleArray; static;
    /// <summary>Script function MergeExtendedArrays, forwarded to IScriptSystemFunctions</summary>
    class function PS_MergeExtendedArrays(const A1, A2: TDynamicExtendedArray): TDynamicExtendedArray; static;
    /// <summary>Script function IsPrime, forwarded to IScriptSystemFunctions</summary>
    class function PS_IsPrime(const ANumber: Int64): Boolean; static;
    /// <summary>Script function RandomRange, forwarded to IScriptSystemFunctions</summary>
    class function PS_RandomRange(const ALow, AHigh: integer): integer; static;
    /// <summary>Script function ConsoleCommand, forwarded to IScriptSystemFunctions</summary>
    class procedure PS_ConsoleCommand(const AValue: string); static;
    /// <summary>Script function GetConsoleStr, forwarded to IScriptSystemFunctions</summary>
    class function PS_GetConsoleStr(const AName: string): string; static;
    /// <summary>Script function SetConsoleStr, forwarded to IScriptSystemFunctions</summary>
    class function PS_SetConsoleStr(const AName: string; const AValue: string): boolean; static;
    /// <summary>Script function GetConsoleInt, forwarded to IScriptSystemFunctions</summary>
    class function PS_GetConsoleInt(const AName: string): integer; static;
    /// <summary>Script function SetConsoleInt, forwarded to IScriptSystemFunctions</summary>
    class function PS_SetConsoleInt(const AName: string; const AValue: integer): boolean; static;
    /// <summary>Script function GetConsoleBool, forwarded to IScriptSystemFunctions</summary>
    class function PS_GetConsoleBool(const AName: string): boolean; static;
    /// <summary>Script function SetConsoleBool, forwarded to IScriptSystemFunctions</summary>
    class function PS_SetConsoleBool(const AName: string; const AValue: boolean): boolean; static;
  end;

implementation

uses
  i_system;

var
  // given by the composition root
  ps_system_ref: IScriptSystemFunctions = nil;

//==============================================================================
//
// PS_ConfigureSystem
//
//==============================================================================
class procedure TScriptSystemImports.PS_ConfigureSystem(const AFunctions: IScriptSystemFunctions);
begin
  ps_system_ref := AFunctions;
end;

procedure PS_ConfigureSystem(const AFunctions: IScriptSystemFunctions);
begin
  TScriptSystemImports.PS_ConfigureSystem(AFunctions);
end;

//==============================================================================
//
// TScriptSystemImports.PS_System
//
//==============================================================================
class function TScriptSystemImports.PS_System: IScriptSystemFunctions;
begin
  if not Assigned(ps_system_ref) then
    I_Error('PS_ConfigureSystem() was not called: the functions of the unit SYSTEM are missing');
  result := ps_system_ref;
end;

//==============================================================================
//
// PS_LevelTime
//
//==============================================================================
class function TScriptSystemImports.PS_LevelTime: integer;
begin
  Result := PS_System.LevelTime;
end;

function PS_LevelTime: integer;
begin
  Result := TScriptSystemImports.PS_LevelTime;
end;

//==============================================================================
//
// PS_Write
//
//==============================================================================
class procedure TScriptSystemImports.PS_Write(const AValue: string);
begin
  PS_System.WriteText(AValue);
end;

procedure PS_Write(const AValue: string);
begin
  TScriptSystemImports.PS_Write(AValue);
end;

//==============================================================================
//
// PS_WriteFmt
//
//==============================================================================
class procedure TScriptSystemImports.PS_WriteFmt(const AFormat: string; const AArguments: array of const);
begin
  PS_System.WriteFormatted(AFormat, AArguments);
end;

procedure PS_WriteFmt(const AFormat: string; const AArguments: array of const);
begin
  TScriptSystemImports.PS_WriteFmt(AFormat, AArguments);
end;

//==============================================================================
//
// PS_Writeln
//
//==============================================================================
class procedure TScriptSystemImports.PS_Writeln(const AValue: string);
begin
  PS_System.WriteLine(AValue);
end;

procedure PS_Writeln(const AValue: string);
begin
  TScriptSystemImports.PS_Writeln(AValue);
end;

//==============================================================================
//
// PS_WritelnFmt
//
//==============================================================================
class procedure TScriptSystemImports.PS_WritelnFmt(const AFormat: string; const AArguments: array of const);
begin
  PS_System.WriteLineFormatted(AFormat, AArguments);
end;

procedure PS_WritelnFmt(const AFormat: string; const AArguments: array of const);
begin
  TScriptSystemImports.PS_WritelnFmt(AFormat, AArguments);
end;

//==============================================================================
//
// PS_OutputDebugString
//
//==============================================================================
class procedure TScriptSystemImports.PS_OutputDebugString(const AValue: string);
begin
  PS_System.WriteDebug(AValue);
end;

procedure PS_OutputDebugString(const AValue: string);
begin
  TScriptSystemImports.PS_OutputDebugString(AValue);
end;

//==============================================================================
//
// PS_OutputDebugStringFmt
//
//==============================================================================
class procedure TScriptSystemImports.PS_OutputDebugStringFmt(const AFormat: string; const AArguments: array of const);
begin
  PS_System.WriteDebugFormatted(AFormat, AArguments);
end;

procedure PS_OutputDebugStringFmt(const AFormat: string; const AArguments: array of const);
begin
  TScriptSystemImports.PS_OutputDebugStringFmt(AFormat, AArguments);
end;

//==============================================================================
//
// PS_BreakPoint
// Actually for debuging the engine, not script
//
//==============================================================================
class procedure TScriptSystemImports.PS_BreakPoint(const AMessage: string);
begin
  PS_System.BreakPoint(AMessage);
end;

procedure PS_BreakPoint(const AMessage: string);
begin
  TScriptSystemImports.PS_BreakPoint(AMessage);
end;

//==============================================================================
//
// PS_FineSine
//
//==============================================================================
class function TScriptSystemImports.PS_FineSine(const AValue: LongWord): Integer;
begin
  Result := PS_System.FineSine(AValue);
end;

function PS_FineSine(const AValue: LongWord): Integer;
begin
  Result := TScriptSystemImports.PS_FineSine(AValue);
end;

//==============================================================================
//
// PS_FineCosine
//
//==============================================================================
class function TScriptSystemImports.PS_FineCosine(const AValue: LongWord): Integer;
begin
  Result := PS_System.FineCosine(AValue);
end;

function PS_FineCosine(const AValue: LongWord): Integer;
begin
  Result := TScriptSystemImports.PS_FineCosine(AValue);
end;

//==============================================================================
//
// PS_FineTangent
//
//==============================================================================
class function TScriptSystemImports.PS_FineTangent(const AValue: LongWord): Integer;
begin
  Result := PS_System.FineTangent(AValue);
end;

function PS_FineTangent(const AValue: LongWord): Integer;
begin
  Result := TScriptSystemImports.PS_FineTangent(AValue);
end;

//==============================================================================
//
// PS_Tan
//
//==============================================================================
class function TScriptSystemImports.PS_Tan(const AValue: Extended): Extended;
begin
  Result := PS_System.TangentOfRadians(AValue);
end;

function PS_Tan(const AValue: Extended): Extended;
begin
  Result := TScriptSystemImports.PS_Tan(AValue);
end;

//==============================================================================
//
// PS_Sin360
//
//==============================================================================
class function TScriptSystemImports.PS_Sin360(const AValue: Extended): Extended;
begin
  Result := PS_System.SineOfDegrees(AValue);
end;

function PS_Sin360(const AValue: Extended): Extended;
begin
  Result := TScriptSystemImports.PS_Sin360(AValue);
end;

//==============================================================================
//
// PS_Cos360
//
//==============================================================================
class function TScriptSystemImports.PS_Cos360(const AValue: Extended): Extended;
begin
  Result := PS_System.CosineOfDegrees(AValue);
end;

function PS_Cos360(const AValue: Extended): Extended;
begin
  Result := TScriptSystemImports.PS_Cos360(AValue);
end;

//==============================================================================
//
// PS_Tan360
//
//==============================================================================
class function TScriptSystemImports.PS_Tan360(const AValue: Extended): Extended;
begin
  Result := PS_System.TangentOfDegrees(AValue);
end;

function PS_Tan360(const AValue: Extended): Extended;
begin
  Result := TScriptSystemImports.PS_Tan360(AValue);
end;

//==============================================================================
//
// PS_Format
//
//==============================================================================
class function TScriptSystemImports.PS_Format(const AFormat: string; const AArguments: array of const): string;
begin
  Result := PS_System.FormatText(AFormat, AArguments);
end;

function PS_Format(const AFormat: string; const AArguments: array of const): string;
begin
  Result := TScriptSystemImports.PS_Format(AFormat, AArguments);
end;

//==============================================================================
//
// PS_IFI
//
//==============================================================================
class function TScriptSystemImports.PS_IFI(const ACondition: boolean; const AIfTrue, AIfFalse: Int64): Int64;
begin
  Result := PS_System.IfInteger(ACondition, AIfTrue, AIfFalse);
end;

function PS_IFI(const ACondition: boolean; const AIfTrue, AIfFalse: Int64): Int64;
begin
  Result := TScriptSystemImports.PS_IFI(ACondition, AIfTrue, AIfFalse);
end;

//==============================================================================
//
// PS_IFF
//
//==============================================================================
class function TScriptSystemImports.PS_IFF(const ACondition: boolean; const AIfTrue, AIfFalse: Extended): Extended;
begin
  Result := PS_System.IfFloat(ACondition, AIfTrue, AIfFalse);
end;

function PS_IFF(const ACondition: boolean; const AIfTrue, AIfFalse: Extended): Extended;
begin
  Result := TScriptSystemImports.PS_IFF(ACondition, AIfTrue, AIfFalse);
end;

//==============================================================================
//
// PS_IFS
//
//==============================================================================
class function TScriptSystemImports.PS_IFS(const ACondition: boolean; const AIfTrue, AIfFalse: string): string;
begin
  Result := PS_System.IfString(ACondition, AIfTrue, AIfFalse);
end;

function PS_IFS(const ACondition: boolean; const AIfTrue, AIfFalse: string): string;
begin
  Result := TScriptSystemImports.PS_IFS(ACondition, AIfTrue, AIfFalse);
end;

//==============================================================================
//
// PS_Odd
//
//==============================================================================
class function TScriptSystemImports.PS_Odd(const AValue: integer): boolean;
begin
  Result := PS_System.IsOdd(AValue);
end;

function PS_Odd(const AValue: integer): boolean;
begin
  Result := TScriptSystemImports.PS_Odd(AValue);
end;

//==============================================================================
//
// PS_Even
//
//==============================================================================
class function TScriptSystemImports.PS_Even(const AValue: integer): boolean;
begin
  Result := PS_System.IsEven(AValue);
end;

function PS_Even(const AValue: integer): boolean;
begin
  Result := TScriptSystemImports.PS_Even(AValue);
end;

//==============================================================================
//
// PS_MergeIntegerArrays
//
//==============================================================================
class function TScriptSystemImports.PS_MergeIntegerArrays(const A1, A2: TDynamicIntegerArray): TDynamicIntegerArray;
begin
  Result := PS_System.MergeIntegerArrays(A1, A2);
end;

function PS_MergeIntegerArrays(const A1, A2: TDynamicIntegerArray): TDynamicIntegerArray;
begin
  Result := TScriptSystemImports.PS_MergeIntegerArrays(A1, A2);
end;

//==============================================================================
//
// PS_MergeInt64Arrays
//
//==============================================================================
class function TScriptSystemImports.PS_MergeInt64Arrays(const A1, A2: TDynamicInt64Array): TDynamicInt64Array;
begin
  Result := PS_System.MergeInt64Arrays(A1, A2);
end;

function PS_MergeInt64Arrays(const A1, A2: TDynamicInt64Array): TDynamicInt64Array;
begin
  Result := TScriptSystemImports.PS_MergeInt64Arrays(A1, A2);
end;

//==============================================================================
//
// PS_MergeLongWordArrays
//
//==============================================================================
class function TScriptSystemImports.PS_MergeLongWordArrays(const A1, A2: TDynamicLongWordArray): TDynamicLongWordArray;
begin
  Result := PS_System.MergeLongWordArrays(A1, A2);
end;

function PS_MergeLongWordArrays(const A1, A2: TDynamicLongWordArray): TDynamicLongWordArray;
begin
  Result := TScriptSystemImports.PS_MergeLongWordArrays(A1, A2);
end;

//==============================================================================
//
// PS_MergeSingleArrays
//
//==============================================================================
class function TScriptSystemImports.PS_MergeSingleArrays(const A1, A2: TDynamicSingleArray): TDynamicSingleArray;
begin
  Result := PS_System.MergeSingleArrays(A1, A2);
end;

function PS_MergeSingleArrays(const A1, A2: TDynamicSingleArray): TDynamicSingleArray;
begin
  Result := TScriptSystemImports.PS_MergeSingleArrays(A1, A2);
end;

//==============================================================================
//
// PS_MergeDoubleArrays
//
//==============================================================================
class function TScriptSystemImports.PS_MergeDoubleArrays(const A1, A2: TDynamicDoubleArray): TDynamicDoubleArray;
begin
  Result := PS_System.MergeDoubleArrays(A1, A2);
end;

function PS_MergeDoubleArrays(const A1, A2: TDynamicDoubleArray): TDynamicDoubleArray;
begin
  Result := TScriptSystemImports.PS_MergeDoubleArrays(A1, A2);
end;

//==============================================================================
//
// PS_MergeExtendedArrays
//
//==============================================================================
class function TScriptSystemImports.PS_MergeExtendedArrays(const A1, A2: TDynamicExtendedArray): TDynamicExtendedArray;
begin
  Result := PS_System.MergeExtendedArrays(A1, A2);
end;

function PS_MergeExtendedArrays(const A1, A2: TDynamicExtendedArray): TDynamicExtendedArray;
begin
  Result := TScriptSystemImports.PS_MergeExtendedArrays(A1, A2);
end;

//==============================================================================
//
// PS_IsPrime
//
//==============================================================================
class function TScriptSystemImports.PS_IsPrime(const ANumber: Int64): Boolean;
begin
  Result := PS_System.IsPrime(ANumber);
end;

function PS_IsPrime(const ANumber: Int64): Boolean;
begin
  Result := TScriptSystemImports.PS_IsPrime(ANumber);
end;

//==============================================================================
//
// PS_RandomRange
//
//==============================================================================
class function TScriptSystemImports.PS_RandomRange(const ALow, AHigh: integer): integer;
begin
  Result := PS_System.RandomRange(ALow, AHigh);
end;

function PS_RandomRange(const ALow, AHigh: integer): integer;
begin
  Result := TScriptSystemImports.PS_RandomRange(ALow, AHigh);
end;

//==============================================================================
//
// PS_ConsoleCommand
//
//==============================================================================
class procedure TScriptSystemImports.PS_ConsoleCommand(const AValue: string);
begin
  PS_System.ExecuteConsoleCommand(AValue);
end;

procedure PS_ConsoleCommand(const AValue: string);
begin
  TScriptSystemImports.PS_ConsoleCommand(AValue);
end;

//==============================================================================
//
// PS_GetConsoleStr
//
//==============================================================================
class function TScriptSystemImports.PS_GetConsoleStr(const AName: string): string;
begin
  Result := PS_System.GetConsoleString(AName);
end;

function PS_GetConsoleStr(const AName: string): string;
begin
  Result := TScriptSystemImports.PS_GetConsoleStr(AName);
end;

//==============================================================================
//
// PS_SetConsoleStr
//
//==============================================================================
class function TScriptSystemImports.PS_SetConsoleStr(const AName: string; const AValue: string): boolean;
begin
  Result := PS_System.SetConsoleString(AName, AValue);
end;

function PS_SetConsoleStr(const AName: string; const AValue: string): boolean;
begin
  Result := TScriptSystemImports.PS_SetConsoleStr(AName, AValue);
end;

//==============================================================================
//
// PS_GetConsoleInt
//
//==============================================================================
class function TScriptSystemImports.PS_GetConsoleInt(const AName: string): integer;
begin
  Result := PS_System.GetConsoleInteger(AName);
end;

function PS_GetConsoleInt(const AName: string): integer;
begin
  Result := TScriptSystemImports.PS_GetConsoleInt(AName);
end;

//==============================================================================
//
// PS_SetConsoleInt
//
//==============================================================================
class function TScriptSystemImports.PS_SetConsoleInt(const AName: string; const AValue: integer): boolean;
begin
  Result := PS_System.SetConsoleInteger(AName, AValue);
end;

function PS_SetConsoleInt(const AName: string; const AValue: integer): boolean;
begin
  Result := TScriptSystemImports.PS_SetConsoleInt(AName, AValue);
end;

//==============================================================================
//
// PS_GetConsoleBool
//
//==============================================================================
class function TScriptSystemImports.PS_GetConsoleBool(const AName: string): boolean;
begin
  Result := PS_System.GetConsoleBoolean(AName);
end;

function PS_GetConsoleBool(const AName: string): boolean;
begin
  Result := TScriptSystemImports.PS_GetConsoleBool(AName);
end;

//==============================================================================
//
// PS_SetConsoleBool
//
//==============================================================================
class function TScriptSystemImports.PS_SetConsoleBool(const AName: string; const AValue: boolean): boolean;
begin
  Result := PS_System.SetConsoleBoolean(AName, AValue);
end;

function PS_SetConsoleBool(const AName: string; const AValue: boolean): boolean;
begin
  Result := TScriptSystemImports.PS_SetConsoleBool(AName, AValue);
end;

end.
