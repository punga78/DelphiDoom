{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the routines that scripts call for SYSTEM and PS_FIXED }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.Routines;

interface

uses
  DelphiDoom.ScriptHost.Fixed.Functions,
  DelphiDoom.ScriptHost.System.Functions;

type
  /// <summary>
  ///   The routine for every function of the units SYSTEM and PS_FIXED, as ps_import.pas always
  ///   registered them: the PS_* procedures of psi_system (that reach the bodies of the class
  ///   TScriptSystemFunctions), the ones of psi_globals (the variables of map and world) and the
  ///   plain routines of the engine that scripts call directly (P_Random, the range tests,
  ///   m_fixed). The order of the functions is the one of the declarations of the groups
  /// </summary>
  TEngineScriptRoutines = class
  public
    /// <summary>
    ///   Returns the table of the routines of the SYSTEM script unit, one per function in the declaration order of
    ///   the group: the PS_ imports of psi_system and psi_globals, the P_Random generator and the range tests of
    ///   d_delphi.
    /// </summary>
    class function SystemRoutines: TScriptSystemRoutines; static;
    /// <summary>
    ///   Returns the table of the routines of the PS_FIXED unit: fixed point multiply, divide, square root and the
    ///   conversions between fixed and float, double and extended (m_fixed).
    /// </summary>
    class function FixedRoutines: TScriptFixedRoutines; static;
  end;

implementation

uses
  d_delphi,
  m_fixed,
  m_rnd,
  psi_globals,
  psi_system;

{ TEngineScriptRoutines }

class function TEngineScriptRoutines.SystemRoutines: TScriptSystemRoutines;
begin
  Result[ssrOutputDebugString] := @TScriptSystemImports.PS_OutputDebugString;
  Result[ssrOutputDebugStringFmt] := @TScriptSystemImports.PS_OutputDebugStringFmt;
  Result[ssrBreakPoint] := @TScriptSystemImports.PS_BreakPoint;
  Result[ssrConsoleCommand] := @TScriptSystemImports.PS_ConsoleCommand;
  Result[ssrGetConsoleStr] := @TScriptSystemImports.PS_GetConsoleStr;
  Result[ssrSetConsoleStr] := @TScriptSystemImports.PS_SetConsoleStr;
  Result[ssrGetConsoleInt] := @TScriptSystemImports.PS_GetConsoleInt;
  Result[ssrSetConsoleInt] := @TScriptSystemImports.PS_SetConsoleInt;
  Result[ssrGetConsoleBool] := @TScriptSystemImports.PS_GetConsoleBool;
  Result[ssrSetConsoleBool] := @TScriptSystemImports.PS_SetConsoleBool;
  Result[ssrWrite] := @TScriptSystemImports.PS_Write;
  Result[ssrWriteFmt] := @TScriptSystemImports.PS_WriteFmt;
  Result[ssrWriteln] := @TScriptSystemImports.PS_Writeln;
  Result[ssrWritelnFmt] := @TScriptSystemImports.PS_WritelnFmt;
  Result[ssrLevelTime] := @TScriptSystemImports.PS_Leveltime;
  Result[ssrFineSine] := @TScriptSystemImports.PS_FineSine;
  Result[ssrFineCosine] := @TScriptSystemImports.PS_FineCosine;
  Result[ssrFineTangent] := @TScriptSystemImports.PS_FineTangent;
  Result[ssrGetMapString] := @TScriptGlobalImports.PS_GetMapStr;
  Result[ssrSetMapString] := @TScriptGlobalImports.PS_SetMapStr;
  Result[ssrGetMapInteger] := @TScriptGlobalImports.PS_GetMapInt;
  Result[ssrSetMapInteger] := @TScriptGlobalImports.PS_SetMapInt;
  Result[ssrGetMapFloat] := @TScriptGlobalImports.PS_GetMapFloat;
  Result[ssrSetMapFloat] := @TScriptGlobalImports.PS_SetMapFloat;
  Result[ssrGetWorldString] := @TScriptGlobalImports.PS_GetWorldStr;
  Result[ssrSetWorldString] := @TScriptGlobalImports.PS_SetWorldStr;
  Result[ssrGetWorldInteger] := @TScriptGlobalImports.PS_GetWorldInt;
  Result[ssrSetWorldInteger] := @TScriptGlobalImports.PS_SetWorldInt;
  Result[ssrGetWorldFloat] := @TScriptGlobalImports.PS_GetWorldFloat;
  Result[ssrSetWorldFloat] := @TScriptGlobalImports.PS_SetWorldFloat;
  Result[ssrTan] := @TScriptSystemImports.PS_Tan;
  Result[ssrSin360] := @TScriptSystemImports.PS_Sin360;
  Result[ssrCos360] := @TScriptSystemImports.PS_Cos360;
  Result[ssrTan360] := @TScriptSystemImports.PS_Tan360;
  Result[ssrP_Random] := @TEngineRandomRoutines.P_Random;
  Result[ssrFormat] := @TScriptSystemImports.PS_Format;
  Result[ssrIsIntegerInRange] := @TDelphiRoutines.IsIntegerInRange;
  Result[ssrIsLongWordInRange] := @TDelphiRoutines.IsLongWordInRange;
  Result[ssrIsSingleInRange] := @TDelphiRoutines.IsFloatInRange;
  Result[ssrIsFloatInRange] := @TDelphiRoutines.IsFloatInRange;
  Result[ssrIsDoubleInRange] := @TDelphiRoutines.IsDoubleInRange;
  Result[ssrIsExtendedInRange] := @TDelphiRoutines.IsExtendedInRange;
  Result[ssrIFI] := @TScriptSystemImports.PS_IFI;
  Result[ssrIFF] := @TScriptSystemImports.PS_IFF;
  Result[ssrIFS] := @TScriptSystemImports.PS_IFS;
  Result[ssrOdd] := @TScriptSystemImports.PS_Odd;
  Result[ssrEven] := @TScriptSystemImports.PS_Even;
  Result[ssrMergeIntegerArrays] := @TScriptSystemImports.PS_MergeIntegerArrays;
  Result[ssrMergeInt64Arrays] := @TScriptSystemImports.PS_MergeInt64Arrays;
  Result[ssrMergeLongWordArrays] := @TScriptSystemImports.PS_MergeLongWordArrays;
  Result[ssrMergeSingleArrays] := @TScriptSystemImports.PS_MergeSingleArrays;
  Result[ssrMergeFloatArrays] := @TScriptSystemImports.PS_MergeSingleArrays;
  Result[ssrMergeDoubleArrays] := @TScriptSystemImports.PS_MergeDoubleArrays;
  Result[ssrMergeExtendedArrays] := @TScriptSystemImports.PS_MergeExtendedArrays;
  Result[ssrIsPrime] := @TScriptSystemImports.PS_IsPrime;
  Result[ssrRandomRange] := @TScriptSystemImports.PS_RandomRange;
end;

class function TEngineScriptRoutines.FixedRoutines: TScriptFixedRoutines;
begin
  Result[sfrFixedMul] := @TEngineFixedRoutines.FixedMulEx;
  Result[sfrFixedDiv] := @TEngineFixedRoutines.FixedDivEx;
  Result[sfrFixedSqrt] := @TEngineFixedRoutines.FixedSqrt;
  Result[sfrFloatToFixed] := @TEngineFixedRoutines.FloatToFixed;
  Result[sfrDoubleToFixed] := @TEngineFixedRoutines.DoubleToFixed;
  Result[sfrExtendedToFixed] := @TEngineFixedRoutines.ExtendedToFixed;
  Result[sfrFixedToFloat] := @TEngineFixedRoutines.FixedToFloat;
  Result[sfrFixedToDouble] := @TEngineFixedRoutines.FixedToDouble;
  Result[sfrFixedToExtended] := @TEngineFixedRoutines.FixedToExtended;
end;

end.
