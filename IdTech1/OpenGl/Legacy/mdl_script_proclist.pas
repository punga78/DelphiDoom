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
//  DDMODEL Script functions import
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit mdl_script_proclist;

{$I Doom32.inc}

interface

uses
  d_delphi,
  ps_compiler,
  ps_runtime;

type
  // the function of the model scripts (it was in ps_proclist.pas, that the other scripts do not use any more:
  // their functions are in the registry of Framework\Scripting\ScriptHost)
  // stile-ok: S06 historic name
  procitem_t = record
    proc: Pointer;
    decl: TString;
    name: TString;
    customresult: TString;
    exportdecl: TString;
    iscomputed: boolean;
  end;
  procitem_tArray = array[0..$FFF] of procitem_t;
  Pprocitem_tArray = ^procitem_tArray;

  // stile-ok: S05 historic list class of the unit
  TMDLProcedureList = class(TObject)
  private
    FList: Pprocitem_tArray;
    FNumItems: integer;
    FRealSize: integer;
  public
    /// <summary>Creates an empty list</summary>
    constructor Create; virtual;
    destructor Destroy; override;
    /// <summary>Adds a function, with its declaration for the scripts</summary>
    procedure Add(const ADecl: string; const AProc: pointer); virtual;
    /// <summary>Declares all the functions to the compiler</summary>
    procedure RegisterProcsComp(ASender: TPSPascalCompiler); virtual;
    /// <summary>Gives all the addresses to the executer</summary>
    procedure RegisterProcsExec(ASender: TPSExec); virtual;
    /// <summary>Empties the list</summary>
    procedure Reset;
    /// <summary>Text of all the declarations</summary>
    function GetDeclarations: string;
    /// <summary>Number of functions in the list</summary>
    property Count: integer read FNumItems;
  end;

//==============================================================================
//
// MDL_Procs
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic list class
  TModelScriptProcRoutines = class sealed
  public
    /// <summary>Creates the list of the functions that the model scripts can call</summary>
    class procedure MDL_InitProcList; static;
    /// <summary>Releases the list of the script functions</summary>
    class procedure MDL_ShutDownProcList; static;
    /// <summary>Declares the script functions to the compiler</summary>
    class procedure MDL_RegisterProcsCompiler(const AC: TPSPascalCompiler); static;
    /// <summary>Gives the addresses of the script functions to the executer</summary>
    class procedure MDL_RegisterProcsExec(const AE: TPSExec); static;
  end;


implementation

uses
  SysUtils,
  mdl_script_model,
  mdl_script_functions;

//==============================================================================
//
// TMDLProcedureList.Create
//
//==============================================================================
constructor TMDLProcedureList.Create;
begin
  FList := nil;
  FNumItems := 0;
  FRealSize := 0;
  inherited Create;
end;

//==============================================================================
//
// TMDLProcedureList.Destroy
//
//==============================================================================
destructor TMDLProcedureList.Destroy;
var
  LI: integer;
begin
  if FRealSize > 0 then
  begin
    for LI := 0 to FRealSize - 1 do
    begin
      FList[LI].decl.Free;
      FList[LI].name.Free;
      FList[LI].exportdecl.Free;
    end;
    ReallocMem(FList, 0);
  end;

  inherited;
end;

//==============================================================================
//
// TMDLProcedureList.Add
//
//==============================================================================
procedure TMDLProcedureList.Add(const ADecl: string; const AProc: pointer);
const
  REALLOCSTEP = 16;
var
  LI: integer;
  LDecl1: string;
begin
  LDecl1 := Trim(ADecl);
  if LDecl1 = '' then
    Exit;

  if LDecl1[Length(LDecl1)] <> ';' then
    LDecl1 := LDecl1 + ';';
  if FNumItems >= FRealSize then
  begin
    ReallocMem(FList, (FRealSize + REALLOCSTEP) * SizeOf(procitem_t));
    for LI := FRealSize to FRealSize + REALLOCSTEP - 1 do
    begin
      FList[LI].decl := TString.Create('');
      FList[LI].name := TString.Create('');
      FList[LI].exportdecl := TString.Create('');
    end;
    FRealSize := FRealSize + REALLOCSTEP;
  end;
  FList[FNumItems].proc := AProc;
  FList[FNumItems].decl.str := LDecl1;
  FList[FNumItems].exportdecl.str := LDecl1;
  FList[FNumItems].iscomputed := true;
  inc(FNumItems);
end;

//==============================================================================
//
// TMDLProcedureList.RegisterProcsComp
//
//==============================================================================
procedure TMDLProcedureList.RegisterProcsComp(ASender: TPSPascalCompiler);
var
  LI: integer;
  LReg: TPSRegProc;
begin
  for LI := 0 to FNumItems - 1 do
  begin
    LReg := ASender.AddDelphiFunction(AnsiString(FList[LI].decl.str));
    if Assigned(LReg) then
    begin
      FList[LI].name.str := string(LReg.Name);
      FList[LI].iscomputed := true;
    end;
  end;
end;

//==============================================================================
//
// TMDLProcedureList.RegisterProcsExec
//
//==============================================================================
procedure TMDLProcedureList.RegisterProcsExec(ASender: TPSExec);
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    if FList[LI].iscomputed then
      ASender.RegisterDelphiFunction(FList[LI].proc, AnsiString(FList[LI].name.str), cdRegister);
end;

//==============================================================================
//
// TMDLProcedureList.Reset
//
//==============================================================================
procedure TMDLProcedureList.Reset;
var
  LI: integer;
begin
  for LI := 0 to FNumItems - 1 do
    FList[LI].iscomputed := false;
end;

//==============================================================================
//
// TMDLProcedureList.GetDeclarations
//
//==============================================================================
function TMDLProcedureList.GetDeclarations: string;
var
  LI: integer;
begin
  Result := '';
  for LI := 0 to FNumItems - 1 do
    Result := Result + FList[LI].exportdecl.str + #13#10;
end;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TMdlScriptProclistData = class sealed
  public
    class var
      proclist: TMDLProcedureList;
  end;

//==============================================================================
//
// MDL_InitProcList
//
//==============================================================================
class procedure TModelScriptProcRoutines.MDL_InitProcList;
begin
  TMdlScriptProclistData.proclist := TMDLProcedureList.Create;

  //--- base functions
  TMdlScriptProclistData.proclist.Add('procedure Write(const parm: string);', @TModelScriptFunctionRoutines.MDLS_Write);
  TMdlScriptProclistData.proclist.Add('procedure WriteFmt(const Fmt: string; const args: array of const);', @TModelScriptFunctionRoutines.MDLS_WriteFmt);
  TMdlScriptProclistData.proclist.Add('procedure Writeln(const parm: string);', @TModelScriptFunctionRoutines.MDLS_Writeln);
  TMdlScriptProclistData.proclist.Add('procedure WritelnFmt(const Fmt: string; const args: array of const);', @TModelScriptFunctionRoutines.MDLS_WritelnFmt);
  TMdlScriptProclistData.proclist.Add('procedure BreakPoint(const msg: string);', @TModelScriptFunctionRoutines.MDLS_BreakPoint);
  TMdlScriptProclistData.proclist.Add('function Tan(const parm: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Tan);
  TMdlScriptProclistData.proclist.Add('function Sin360(const parm: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Sin360);
  TMdlScriptProclistData.proclist.Add('function Cos360(const parm: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Cos360);
  TMdlScriptProclistData.proclist.Add('function Tan360(const parm: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Tan360);
  TMdlScriptProclistData.proclist.Add('function Format(const Fmt: string; const args: array of const): string;', @TModelScriptFunctionRoutines.MDLS_Format);
  TMdlScriptProclistData.proclist.Add('function IFI(const condition: boolean; const iftrue, iffalse: Int64): Int64;', @TModelScriptFunctionRoutines.MDLS_IFI);
  TMdlScriptProclistData.proclist.Add('function IFF(const condition: boolean; const iftrue, iffalse: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_IFF);
  TMdlScriptProclistData.proclist.Add('function IFS(const condition: boolean; const iftrue, iffalse: string): string;', @TModelScriptFunctionRoutines.MDLS_IFS);
  TMdlScriptProclistData.proclist.Add('function Odd(const x: integer): boolean;', @TModelScriptFunctionRoutines.MDLS_Odd);
  TMdlScriptProclistData.proclist.Add('function Even(const x: integer): boolean;', @TModelScriptFunctionRoutines.MDLS_Even);
  TMdlScriptProclistData.proclist.Add('function MergeIntegerArrays(const A1, A2: TIntegerArray): TIntegerArray;', @TModelScriptFunctionRoutines.MDLS_MergeIntegerArrays);
  TMdlScriptProclistData.proclist.Add('function MergeInt64Arrays(const A1, A2: TInt64Array): TInt64Array;', @TModelScriptFunctionRoutines.MDLS_MergeInt64Arrays);
  TMdlScriptProclistData.proclist.Add('function MergeLongWordArrays(const A1, A2: TLongWordArray): TLongWordArray;', @TModelScriptFunctionRoutines.MDLS_MergeLongWordArrays);
  TMdlScriptProclistData.proclist.Add('function MergeSingleArrays(const A1, A2: TSingleArray): TSingleArray;', @TModelScriptFunctionRoutines.MDLS_MergeSingleArrays);
  TMdlScriptProclistData.proclist.Add('function MergeFloatArrays(const A1, A2: TFloatArray): TFloatArray;', @TModelScriptFunctionRoutines.MDLS_MergeSingleArrays);
  TMdlScriptProclistData.proclist.Add('function MergeDoubleArrays(const A1, A2: TDoubleArray): TDoubleArray;', @TModelScriptFunctionRoutines.MDLS_MergeDoubleArrays);
  TMdlScriptProclistData.proclist.Add('function MergeExtendedArrays(const A1, A2: TExtendedArray): TExtendedArray;', @TModelScriptFunctionRoutines.MDLS_MergeExtendedArrays);
  TMdlScriptProclistData.proclist.Add('function IsPrime(const N: Int64): Boolean;', @TModelScriptFunctionRoutines.MDLS_IsPrime);
  TMdlScriptProclistData.proclist.Add('function IsIntegerInRange(const test, f1, f2: integer): boolean;', @TModelScriptFunctionRoutines.MDLS_IsIntegerInRange);
  TMdlScriptProclistData.proclist.Add('function IsLongWordInRange(const test, f1, f2: LongWord): boolean;', @TModelScriptFunctionRoutines.MDLS_IsLongWordInRange);
  TMdlScriptProclistData.proclist.Add('function IsFloatInRange(const test, f1, f2: single): boolean;', @TModelScriptFunctionRoutines.MDLS_IsFloatInRange);
  TMdlScriptProclistData.proclist.Add('function IsSingleInRange(const test, f1, f2: single): boolean;', @TModelScriptFunctionRoutines.MDLS_IsFloatInRange);
  TMdlScriptProclistData.proclist.Add('function IsDoubleInRange(const test, f1, f2: double): boolean;', @TModelScriptFunctionRoutines.MDLS_IsDoubleInRange);
  TMdlScriptProclistData.proclist.Add('function IsExtendedInRange(const test, f1, f2: Extended): boolean;', @TModelScriptFunctionRoutines.MDLS_IsExtendedInRange);
  TMdlScriptProclistData.proclist.Add('function Sqr(const x: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Sqr);
  TMdlScriptProclistData.proclist.Add('function Sqrt(const x: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Sqrt);
  TMdlScriptProclistData.proclist.Add('function Cube(const x: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Cube);
  TMdlScriptProclistData.proclist.Add('function ArcCos(const X : Extended) : Extended;', @TModelScriptFunctionRoutines.MDLS_ArcCos);
  TMdlScriptProclistData.proclist.Add('function ArcSin(const X : Extended) : Extended;', @TModelScriptFunctionRoutines.MDLS_ArcSin);
  TMdlScriptProclistData.proclist.Add('function ArcTan2(const Y, X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_ArcTan2);
  TMdlScriptProclistData.proclist.Add('procedure SinCosE(const Theta: Extended; var S, C: Extended);', @TModelScriptFunctionRoutines.MDLS_SinCosE);
  TMdlScriptProclistData.proclist.Add('procedure SinCosD(const Theta: Extended; var S, C: Double);', @TModelScriptFunctionRoutines.MDLS_SinCosD);
  TMdlScriptProclistData.proclist.Add('procedure SinCosF(const Theta: Extended; var S, C: Single);', @TModelScriptFunctionRoutines.MDLS_SinCosF);
  TMdlScriptProclistData.proclist.Add('function Cosh(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Cosh);
  TMdlScriptProclistData.proclist.Add('function Sinh(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Sinh);
  TMdlScriptProclistData.proclist.Add('function Tanh(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Tanh);
  TMdlScriptProclistData.proclist.Add('function ArcCosh(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_ArcCosh);
  TMdlScriptProclistData.proclist.Add('function ArcSinh(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_ArcSinh);
  TMdlScriptProclistData.proclist.Add('function ArcTanh(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_ArcTanh);
  TMdlScriptProclistData.proclist.Add('function Log10(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Log10);
  TMdlScriptProclistData.proclist.Add('function Log2(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Log2);
  TMdlScriptProclistData.proclist.Add('function Ln(const X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Ln);
  TMdlScriptProclistData.proclist.Add('function LogN(const Base, X: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_LogN);
  TMdlScriptProclistData.proclist.Add('function IntPower(const Base: Extended; const Exponent: Integer): Extended;', @TModelScriptFunctionRoutines.MDLS_IntPower);
  TMdlScriptProclistData.proclist.Add('function Power(const Base, Exponent: Extended): Extended;', @TModelScriptFunctionRoutines.MDLS_Power);
  TMdlScriptProclistData.proclist.Add('function Ceil(const X: Extended): Integer;', @TModelScriptFunctionRoutines.MDLS_Ceil);
  TMdlScriptProclistData.proclist.Add('function Floor(const X: Extended): Integer;', @TModelScriptFunctionRoutines.MDLS_Floor);
  //--- model drawing functions (OpenGL wrapper)
  TMdlScriptProclistData.proclist.Add('procedure glBegin(const mode: GLenum);', @TModelScriptModelRoutines.MDLS_glBegin);
  TMdlScriptProclistData.proclist.Add('procedure glEnd;', @TModelScriptModelRoutines.MDLS_glEnd);
  TMdlScriptProclistData.proclist.Add('procedure glTexCoord2f(const s, t: GLfloat);', @TModelScriptModelRoutines.MDLS_glTexCoord2f);
  TMdlScriptProclistData.proclist.Add('procedure glVertex3f(const x, y, z: GLfloat);', @TModelScriptModelRoutines.MDLS_glVertex3f);
  TMdlScriptProclistData.proclist.Add('procedure glColor3f(const r, g, b: GLfloat);', @TModelScriptModelRoutines.MDLS_glColor3f);
  TMdlScriptProclistData.proclist.Add('procedure glColor4f(const r, g, b, a: GLfloat);', @TModelScriptModelRoutines.MDLS_glColor4f);
  TMdlScriptProclistData.proclist.Add('procedure glNormal3f(const nx, ny, nz: GLfloat);', @TModelScriptModelRoutines.MDLS_glNormal3f);
  TMdlScriptProclistData.proclist.Add('procedure glMatrixMode(const mode: LongWord);', @TModelScriptModelRoutines.MDLS_glMatrixMode);
  TMdlScriptProclistData.proclist.Add('procedure glPushMatrix;', @TModelScriptModelRoutines.MDLS_glPushMatrix);
  TMdlScriptProclistData.proclist.Add('procedure glPopMatrix;', @TModelScriptModelRoutines.MDLS_glPopMatrix);
  TMdlScriptProclistData.proclist.Add('procedure glTranslatef(const x, y, z: GLfloat);', @TModelScriptModelRoutines.MDLS_glTranslatef);
  TMdlScriptProclistData.proclist.Add('procedure glRotatef(const a, x, y, z: GLfloat);', @TModelScriptModelRoutines.MDLS_glRotatef);
  TMdlScriptProclistData.proclist.Add('procedure glLoadIdentity;', @TModelScriptModelRoutines.MDLS_glLoadIdentity);
  TMdlScriptProclistData.proclist.Add('procedure glScalef(const x, y, z: GLfloat);', @TModelScriptModelRoutines.MDLS_glScalef);
  TMdlScriptProclistData.proclist.Add('procedure SetFrame(const frm: integer);', @TModelScriptModelRoutines.MDLS_SetFrame);
  TMdlScriptProclistData.proclist.Add('procedure CallFrame(const frm: integer);', @TModelScriptModelRoutines.MDLS_CallFrame);
end;

//==============================================================================
//
// MDL_ShutDownProcList
//
//==============================================================================
class procedure TModelScriptProcRoutines.MDL_ShutDownProcList;
begin
  TMdlScriptProclistData.proclist.Free;
end;

//==============================================================================
//
// MDL_RegisterProcsCompiler
//
//==============================================================================
class procedure TModelScriptProcRoutines.MDL_RegisterProcsCompiler(const AC: TPSPascalCompiler);
begin
  TMdlScriptProclistData.proclist.RegisterProcsComp(AC);
end;

//==============================================================================
//
// MDL_RegisterProcsExec
//
//==============================================================================
class procedure TModelScriptProcRoutines.MDL_RegisterProcsExec(const AE: TPSExec);
begin
  TMdlScriptProclistData.proclist.RegisterProcsExec(AE);
end;

end.
