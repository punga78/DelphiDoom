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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit DelphiDoom.Engine.ActorDef.MissingEvaluator;

interface

uses
  DelphiDoom.Scanner.ContextEvaluator.Intf;

type
  /// <summary>
  ///   Stands for the evaluator of a parameter list that was made without one (a list of
  ///   numbers, as P_CheckStateArgs makes): the first time the list asks for it, it is
  ///   a fatal error, as it was
  /// </summary>
  TEngineMissingEvaluator = class(TInterfacedObject, IContextExpressionEvaluator)
  strict private
    FDeclaration: string;
    procedure Fail;
  public
    /// <summary>
    ///   Keeps ADeclaration, the text of the parameter list that was built without an expression evaluator, only to
    ///   quote it in the error message raised if the list is ever evaluated.
    /// </summary>
    constructor Create(const ADeclaration: string);
    /// <summary>
    ///   Never evaluates anything: it stops the game with I_Error quoting the parameter declaration, because a list
    ///   of plain numbers has no evaluator for AContext and AExpression. The empty result is never reached.
    /// </summary>
    function Evaluate(AContext: Pointer; const AExpression: string): string;
    /// <summary>
    ///   Never answers: it stops the game with I_Error quoting the parameter declaration, since this stand-in has no
    ///   evaluator to decide whether AToken is a single token.
    /// </summary>
    function IsSingleToken(const AToken: string): Boolean;
  end;

implementation

uses
  i_system;

{ TEngineMissingEvaluator }

constructor TEngineMissingEvaluator.Create(const ADeclaration: string);
begin
  inherited Create;
  FDeclaration := ADeclaration;
end;

procedure TEngineMissingEvaluator.Fail;
begin
  I_Error('TCustomParamList.Evaluator(): the parameters "%s" need the evaluator of the expressions, that was not given', [FDeclaration]);
end;

function TEngineMissingEvaluator.Evaluate(AContext: Pointer; const AExpression: string): string;
begin
  Fail;
  Result := '';
end;

function TEngineMissingEvaluator.IsSingleToken(const AToken: string): Boolean;
begin
  Fail;
  Result := False;
end;

end.
