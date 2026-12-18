{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the constants of the scripts in the compiler      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Constants.Compiler;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  ps_defs,
  ps_compiler,
  DelphiDoom.ScriptHost.Constants.Intf,
  DelphiDoom.ScriptHost.ScriptConstantTable.Intf;

type
  /// <summary>The table of constants that writes in a compiler of scripts (AddConstant)</summary>
  TScriptCompilerConstants = class(TInterfacedObject, IScriptConstantTable)
  strict private
    FCompiler: TPSPascalCompiler;
    FIntegerType: TPSType;
    FLongWordType: TPSType;
    FExtendedType: TPSType;
  public
    /// <summary>The compiler must know the types integer, longword and extended</summary>
    constructor Create(const ACompiler: TPSPascalCompiler);
    /// <summary>
    /// Adds an integer constant to the compiler.
    /// </summary>
    procedure AddInteger(const AName: string; const AValue: Integer);
    /// <summary>
    /// Adds a longword constant to the compiler.
    /// </summary>
    procedure AddLongWord(const AName: string; const AValue: Cardinal);
    /// <summary>
    /// Adds an extended constant to the compiler without losing precision.
    /// </summary>
    procedure AddExtended(const AName: string; const AValue: Extended);
  end;

implementation

uses
  System.SysUtils;

{ TScriptCompilerConstants }

constructor TScriptCompilerConstants.Create(const ACompiler: TPSPascalCompiler);
begin
  inherited Create;
  if not Assigned(ACompiler) then
    raise EArgumentNilException.Create('ACompiler');
  FCompiler := ACompiler;
  FExtendedType := ACompiler.FindType('extended');
  FIntegerType := ACompiler.FindType('integer');
  FLongWordType := ACompiler.FindType('longword');
end;

procedure TScriptCompilerConstants.AddInteger(const AName: string; const AValue: Integer);
begin
  FCompiler.AddConstant(TbtString(AName), FIntegerType).Value.ts32 := AValue;
end;

procedure TScriptCompilerConstants.AddLongWord(const AName: string; const AValue: Cardinal);
begin
  FCompiler.AddConstant(TbtString(AName), FLongWordType).Value.tu32 := AValue;
end;

procedure TScriptCompilerConstants.AddExtended(const AName: string; const AValue: Extended);
begin
  FCompiler.AddConstant(TbtString(AName), FExtendedType).Value.textended := AValue;
end;

end.
