{******************************************************************************}
{                                                                              }
{  DelphiDoom: Script - implementation of IScriptLibrary                       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Script.Engine;

{$I DelphiDoom.Script.inc}

interface

uses
  System.SysUtils, DelphiDoom.Script.Intf;

type
  /// <summary>
  ///   Root of the library: creates the compilers and the executors. Never
  ///   lets an exception cross the interface
  /// </summary>
  TScriptEngine = class(TInterfacedObject, IScriptLibrary)
  public
    /// <summary>
    /// Creates a compiler with the standard keywords.
    /// </summary>
    /// <returns>SCRIPT_ERROR_MEMORY on out of memory, SCRIPT_ERROR_INTERNAL for any other
    /// exception.</returns>
    function CreateCompiler(out ACompiler: IScriptCompiler): Integer; stdcall;
    /// <summary>
    /// Creates a compiler with the keyword table chosen (standard or model).
    /// </summary>
    /// <returns>SCRIPT_ERROR_ARGUMENT for another keyword value.</returns>
    function CreateCompilerEx(AKeywords: Integer;
      out ACompiler: IScriptCompiler): Integer; stdcall;
    /// <summary>
    /// Creates an executor ready to take host functions and bytecode.
    /// </summary>
    function CreateExecutor(out AExecutor: IScriptExecutor): Integer; stdcall;
  end;

implementation

uses
  DelphiDoom.Script.Engine.Compiler, DelphiDoom.Script.Engine.Executor;

{ TScriptEngine }

function TScriptEngine.CreateCompiler(out ACompiler: IScriptCompiler): Integer;
begin
  ACompiler := nil;
  try
    ACompiler := TScriptCompilerEngine.Create;
    Result := SCRIPT_OK;
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptEngine.CreateCompilerEx(AKeywords: Integer;
  out ACompiler: IScriptCompiler): Integer;
begin
  ACompiler := nil;
  if (AKeywords <> SCRIPT_KEYWORDS_STANDARD) and (AKeywords <> SCRIPT_KEYWORDS_MODEL) then
    Exit(SCRIPT_ERROR_ARGUMENT);

  try
    ACompiler := TScriptCompilerEngine.Create(AKeywords);
    Result := SCRIPT_OK;
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

function TScriptEngine.CreateExecutor(out AExecutor: IScriptExecutor): Integer;
begin
  AExecutor := nil;
  try
    AExecutor := TScriptExecutorEngine.Create;
    Result := SCRIPT_OK;
  except
    on EOutOfMemory do
      Result := SCRIPT_ERROR_MEMORY;
    on Exception do
      Result := SCRIPT_ERROR_INTERNAL;
  end;
end;

end.
