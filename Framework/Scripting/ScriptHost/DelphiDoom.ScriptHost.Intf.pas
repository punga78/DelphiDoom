{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the contracts of the registry of host functions   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  ps_compiler,
  ps_runtime;

type
  /// <summary>Where a group writes the functions that scripts can call</summary>
  IScriptFunctionTable = interface
    ['{5B1E3C7A-94D2-4F0B-A6E8-31C7D90F2B54}']
    /// <summary>
    ///   Adds a function. The declaration is the text that the compiler of the scripts reads
    ///   (a closing semicolon is added if it is missing); ACode is the routine to call. An empty
    ///   declaration is ignored
    /// </summary>
    procedure Add(const ADeclaration: string; const ACode: Pointer);
    /// <summary>
    ///   Adds a procedure that gives back an object of a class of the scripts: the compiler reads
    ///   the declaration with AResultType as its result, tools show AExportDeclaration
    /// </summary>
    procedure AddWithCustomResult(const ADeclaration, AResultType, AExportDeclaration: string;
      const ACode: Pointer);
    /// <summary>
    ///   Adds a function that is a method of AInstance (ACode is the address of the method, as
    ///   @TClass.Method gives it): the interpreter calls it with AInstance as Self. The object
    ///   must live as long as the interpreters that registered it
    /// </summary>
    procedure AddMethod(const ADeclaration: string; const AInstance: TObject; const ACode: Pointer);
    /// <summary>AddWithCustomResult for a method of AInstance (see AddMethod)</summary>
    procedure AddMethodWithCustomResult(const ADeclaration, AResultType, AExportDeclaration: string;
      const AInstance: TObject; const ACode: Pointer);
  end;

implementation

end.
