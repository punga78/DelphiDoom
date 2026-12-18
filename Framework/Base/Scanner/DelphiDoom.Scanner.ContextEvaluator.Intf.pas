{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - the contracts of the expressions on a context  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Scanner.ContextEvaluator.Intf;

{$I DelphiDoom.Scanner.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   A function of the expressions that reads a context (for the engine, the actor whose
  ///   parameters are evaluated). The context is an opaque pointer: the library never looks
  ///   at it. The arguments are texts as in TExpressionFunction
  /// </summary>
  TContextExpressionFunction = reference to function(AContext: Pointer;
    const AParams: TArray<string>): string;

  /// <summary>Evaluates the expressions of the parameters of an actor (the old SC_EvaluateActorExpression)</summary>
  IContextExpressionEvaluator = interface
    ['{8B47D0C3-2F95-4A6E-B13D-E6C058A7942F}']
    /// <summary>
    ///   The value of the expression with AContext as the context of the functions. An
    ///   expression that raises an exception gives back its own text
    /// </summary>
    function Evaluate(AContext: Pointer; const AExpression: string): string;
    /// <summary>True for the name (any case) of a function that takes no arguments</summary>
    function IsSingleToken(const AToken: string): Boolean;
  end;

implementation

end.
