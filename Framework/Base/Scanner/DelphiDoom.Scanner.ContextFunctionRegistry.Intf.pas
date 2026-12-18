{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - IContextFunctionRegistry                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.ContextFunctionRegistry.Intf;

{$I DelphiDoom.Scanner.inc}

interface

uses
  System.SysUtils, DelphiDoom.Scanner.ContextEvaluator.Intf;

type
  /// <summary>Where the functions that read the context are added</summary>
  IContextFunctionRegistry = interface
    ['{1E6A3F52-B7C4-4D19-8E05-72A9C3D6F481}']
    /// <summary>
    ///   Adds a function; the name is read in upper case and a name already used is an
    ///   EExpressionException. A function without arguments (AParams = 0) is also a
    ///   single token (IsSingleToken)
    /// </summary>
    procedure AddFunction(const AName: string; const AFunction: TContextExpressionFunction;
      AParams: Integer);
  end;

implementation

end.
