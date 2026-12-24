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
//  Script main execute function for DDMODELs
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit mdl_script;

{$I Doom32.inc}

interface

uses
  SysUtils,
  Classes,
  i_system;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TModelScriptRoutines = class sealed
  public
    /// <summary>Compiles and runs the script of a procedural model</summary>
    class function MDL_ExecuteScript(const AScript: string): boolean; static;
  end;


implementation

uses
  d_delphi,
  mdl_script_proclist,
  mdl_script_functions,
  ps_keywords,
  ps_compiler,
  ps_defs,
  ps_runtime;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods (issue #266): their signatures use types that the
  ///   interface section does not see
  /// </summary>
  TModelScriptLocalRoutines = class sealed
  public
    /// <summary>Declares types and constants to the compiler of the model scripts</summary>
    class function ScriptOnUses(ASender: TPSPascalCompiler; const AName: TbtString): Boolean; static;
  end;

//==============================================================================
//
// ScriptOnUses
//
//==============================================================================
class function TModelScriptLocalRoutines.ScriptOnUses(ASender: TPSPascalCompiler; const AName: TbtString): Boolean;
var
  LUT_integer: TPSType;
  LUT_longword: TPSType;
  LUT_extended: TPSType;
begin
  if AName = 'SYSTEM' then
  begin
    ASender.AddTypeS('TIntegerArray', 'array of integer');
    ASender.AddTypeS('TInt64Array', 'array of int64');
    ASender.AddTypeS('TLongWordArray', 'array of LongWord');
    ASender.AddTypeS('TSingleArray', 'array of single');
    ASender.AddTypeS('TFloatArray', 'array of single');
    ASender.AddTypeS('TDoubleArray', 'array of double');
    ASender.AddTypeS('TExtendedArray', 'array of extended');
    ASender.AddTypeS('float', 'single');
    ASender.AddTypeS('real', 'double');
    ASender.AddTypeS('GLenum', 'longword');
    ASender.AddTypeS('GLboolean', 'boolean');
    ASender.AddTypeS('GLbitfield', 'longword');
    ASender.AddTypeS('GLbyte', 'Shortint');
    ASender.AddTypeS('GLshort', 'SmallInt');
    ASender.AddTypeS('GLint', 'Integer');
    ASender.AddTypeS('GLsizei', 'Integer');
    ASender.AddTypeS('GLubyte', 'Byte');
    ASender.AddTypeS('GLushort', 'Word');
    ASender.AddTypeS('GLuint', 'longword');
    ASender.AddTypeS('GLfloat', 'Single');
    ASender.AddTypeS('GLclampf', 'Single');
    ASender.AddTypeS('GLdouble', 'Double');
    ASender.AddTypeS('GLclampd', 'Double');
    ASender.AddTypeS('GLint64', 'int64');

    LUT_extended := ASender.FindType('extended');
    LUT_integer := ASender.FindType('integer');
    LUT_longword := ASender.FindType('longword');
    ASender.AddConstant('NaN', LUT_extended).Value.textended := 0.0 / 0.0;
    ASender.AddConstant('Infinity', LUT_extended).Value.textended := 1.0 / 0.0;
    ASender.AddConstant('NegInfinity', LUT_extended).Value.textended := - 1.0 / 0.0;
    ASender.AddConstant('MAXINT', LUT_integer).Value.ts32 := MAXINT;

    ASender.AddConstant('GL_LINES', LUT_longword).Value.tu32 := $0001;
    ASender.AddConstant('GL_LINE_LOOP', LUT_longword).Value.tu32 := $0002;
    ASender.AddConstant('GL_LINE_STRIP', LUT_longword).Value.tu32 := $0003;
    ASender.AddConstant('GL_TRIANGLES', LUT_longword).Value.tu32 := $0004;
    ASender.AddConstant('GL_TRIANGLE_STRIP', LUT_longword).Value.tu32 := $0005;
    ASender.AddConstant('GL_TRIANGLE_FAN', LUT_longword).Value.tu32 := $0006;
    ASender.AddConstant('GL_QUADS', LUT_longword).Value.tu32 := $0007;
    ASender.AddConstant('GL_QUAD_STRIP', LUT_longword).Value.tu32 := $0008;
    ASender.AddConstant('GL_POLYGON', LUT_longword).Value.tu32 := $0009;
    ASender.AddConstant('GL_MODELVIEW', LUT_longword).Value.tu32 := $1700;
    ASender.AddConstant('GL_PROJECTION', LUT_longword).Value.tu32 := $1701;
    ASender.AddConstant('GL_TEXTURE', LUT_longword).Value.tu32 := $1702;
    ASender.AddConstant('GL_COLOR', LUT_longword).Value.tu32 := $1800;

    TModelScriptProcRoutines.MDL_RegisterProcsCompiler(ASender);

    Result := True;
  end
  else
    Result := False;
end;

//==============================================================================
//
// MDL_ExecuteScript
//
//==============================================================================
class function TModelScriptRoutines.MDL_ExecuteScript(const AScript: string): boolean;
var
  LI: integer;
  LCompiler: TPSPascalCompiler;
  LExec: TPSExec;
{$IFDEF UNICODE}LData: AnsiString;
{$ELSE}LData: string;
{$ENDIF}
begin
  TModelScriptProcRoutines.MDL_InitProcList;

  LCompiler := TPSPascalCompiler.Create(@DDModelScriptLookupTable, DDMODELSCRIPT_KEYWORD_COUNT); // create an instance of the compiler.
  LCompiler.OnUses := TModelScriptLocalRoutines.ScriptOnUses; // assign the OnUses event.
  if not LCompiler.Compile(AnsiString(AScript)) then  // Compile the Pascal script into bytecode.
  begin
    for LI := 0 to LCompiler.MsgCount - 1 do
      I_Warning(Format('MDL_ExecuteScript(): Pos: %.*d, "%s"', [6,  LCompiler.Msg[LI].Pos, LCompiler.Msg[LI].MessageToString]));

    LCompiler.Free;
    TModelScriptProcRoutines.MDL_ShutDownProcList;
    Result := False;
    Exit;
  end;

  LCompiler.GetOutput(LData); // Save the output of the compiler in the string Data.
  LCompiler.Free; // After compiling the script, there is no need for the compiler anymore.

  TConsolePrinter.Printf('Compile successful'#13#10);

  LExec := TPSExec.Create;  // Create an instance of the executer.

  TModelScriptProcRoutines.MDL_RegisterProcsExec(LExec);

  if not LExec.LoadData(LData) then // Load the data from the Data string.
  begin
    I_Warning('MDL_ExecuteScript(): Can not run script, internal error!');
    { For some reason the script could not be loaded. This is usually the case when a
      library that has been used at compile time isn't registered at runtime. }
    LExec.Free;
     // You could raise an exception here.
    TModelScriptProcRoutines.MDL_ShutDownProcList;
    Result := False;
    Exit;
  end;

  TConsolePrinter.Printf('Running...'#13#10);
  LExec.RunScript; // Run the script.
  LExec.Free; // Free the executer.

  TModelScriptProcRoutines.MDL_ShutDownProcList;

  Result := True;

  TConsolePrinter.Printf('Done'#13#10);
end;

end.

