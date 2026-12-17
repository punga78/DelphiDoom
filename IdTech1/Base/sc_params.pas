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

//
// JVAL
// Dynamic Custom Parameter List for ACTORDEF LUMPS
//
// Facade (issue #185, slice 1b): the list is IdTech1\ActorDef\DelphiDoom.ActorDef.ParamList; this
// class keeps the properties that the actions and the DEHACKED applier use. The kinds of
// parameter that read a map or world variable or a custom parameter (GLBF_MAP_*,
// GLBF_WORLD_*, GLBF_MOBJ_*) were never stored by the old code (every one of them became an
// expression of the evaluator) and are gone.

unit sc_params;

{$I Doom32.inc}

interface

uses
  m_fixed,
  DelphiDoom.ActorDef.ParamList,
  DelphiDoom.ActorDef.ParamList.Intf,
  DelphiDoom.Scanner.ContextEvaluator.Intf;

type
  /// <summary>
  ///   The parameters of an action, plus the routine that evaluates a parameter written as text (issue #266):
  ///   the old name stays as a one line delegate
  /// </summary>
  TCustomParamList = class
  strict private
    /// <summary>
    ///   The random numbers of RANDOM and FRANDOM, made when first needed
    /// </summary>
    class function GetParamRandom: IActorDefParamRandom; static;
  private
    FList: TActorDefParamList;
    function GetActor: pointer;
    procedure SetActor(const AValue: pointer);
    function GetCount: integer;
    function GetDeclaration: string;
    function GetIsComputed(AIndex: integer): boolean;
    function GetInteger(AIndex: integer): integer;
    procedure PutInteger(AIndex: integer; const AValue: integer);
    function GetFloat(AIndex: integer): single;
    procedure PutFloat(AIndex: integer; const AValue: single);
    function GetFixed(AIndex: integer): fixed_t;
    function GetMBF21Fixed(AIndex: integer): fixed_t;
    function GetBool(AIndex: integer): boolean;
    function GetString(AIndex: integer): string;
    function GetEvaluateString(AIndex: integer): string;
  public
    /// <summary>
    ///   AEvaluator reads the expressions of the parameters (the one that the composition root
    ///   gives to the DEHACKED applier); it may be nil only for a list of numbers, that never
    ///   asks it (P_CheckStateArgs)
    /// </summary>
    constructor Create(const AText: string; const AEvaluator: IContextExpressionEvaluator);
    destructor Destroy; override;
    /// <summary>
    ///   The number of the parameters
    /// </summary>
    property Count: integer read GetCount;
    /// <summary>
    ///   True if the parameter is an expression
    /// </summary>
    property IsComputed[index: integer]: boolean read GetIsComputed;
    /// <summary>
    ///   The parameter as an integer
    /// </summary>
    property IntVal[index: integer]: integer read GetInteger write PutInteger;
    /// <summary>
    ///   The parameter as a floating point number
    /// </summary>
    property FloatVal[index: integer]: single read GetFloat write PutFloat;
    /// <summary>
    ///   The parameter as a fixed point number
    /// </summary>
    property FixedVal[index: integer]: fixed_t read GetFixed;
    /// <summary>
    ///   The parameter as a MBF21 fixed point number
    /// </summary>
    property MBF21FixedVal[index: integer]: fixed_t read GetMBF21Fixed;
    /// <summary>
    ///   The parameter as a boolean
    /// </summary>
    property BoolVal[index: integer]: boolean read GetBool;
    /// <summary>
    ///   The text of the parameter
    /// </summary>
    property StrVal[index: integer]: string read GetString;
    /// <summary>
    ///   The text of the parameter after the evaluation
    /// </summary>
    property EvaluateStrVal[index: integer]: string read GetEvaluateString;
    /// <summary>
    ///   The text of the whole list
    /// </summary>
    property Declaration: string read GetDeclaration;
    /// <summary>
    ///   The object that the expressions refer to
    /// </summary>
    property Actor: pointer read GetActor write SetActor;
    /// <summary>
    ///   Evaluates a parameter written as text
    /// </summary>
    class function SC_EvalString(const AToken: string): string; static;
  end;

implementation

uses
  DelphiDoom.ActorDef.ParamString,
  DelphiDoom.Engine.ActorDef.MissingEvaluator,
  DelphiDoom.Engine.ActorDef.ParamRandom;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TCustomParamListData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // N_Random for RANDOM and FRANDOM; made when the first list needs it
      paramrandom: IActorDefParamRandom = nil;
  end;

//==============================================================================
//
// GetParamRandom
//
//==============================================================================
class function TCustomParamList.GetParamRandom: IActorDefParamRandom;
begin
  if not Assigned(TCustomParamListData.paramrandom) then
    TCustomParamListData.paramrandom := TEngineParamRandom.Create;
  result := TCustomParamListData.paramrandom;
end;

//==============================================================================
//
// TCustomParamList.Create
//
//==============================================================================
constructor TCustomParamList.Create(const AText: string; const AEvaluator: IContextExpressionEvaluator);
var
  LEvaluator: IContextExpressionEvaluator;
begin
  LEvaluator := AEvaluator;
  if not Assigned(LEvaluator) then
    LEvaluator := TEngineMissingEvaluator.Create(AText);
  FList := TActorDefParamList.Create(AText, LEvaluator, GetParamRandom);
end;

//==============================================================================
//
// TCustomParamList.Destroy
//
//==============================================================================
destructor TCustomParamList.Destroy;
begin
  FList.Free;
  inherited Destroy;
end;

function TCustomParamList.GetActor: pointer;
begin
  result := FList.Context;
end;

procedure TCustomParamList.SetActor(const AValue: pointer);
begin
  FList.Context := AValue;
end;

function TCustomParamList.GetCount: integer;
begin
  result := FList.Count;
end;

function TCustomParamList.GetDeclaration: string;
begin
  result := FList.Declaration;
end;

function TCustomParamList.GetIsComputed(AIndex: integer): boolean;
begin
  result := FList.IsComputed(AIndex);
end;

function TCustomParamList.GetInteger(AIndex: integer): integer;
begin
  result := FList.GetInteger(AIndex);
end;

procedure TCustomParamList.PutInteger(AIndex: integer; const AValue: integer);
begin
  FList.SetInteger(AIndex, AValue);
end;

function TCustomParamList.GetFloat(AIndex: integer): single;
begin
  result := FList.GetFloat(AIndex);
end;

procedure TCustomParamList.PutFloat(AIndex: integer; const AValue: single);
begin
  FList.SetFloat(AIndex, AValue);
end;

function TCustomParamList.GetFixed(AIndex: integer): fixed_t;
begin
  result := FList.GetFixed(AIndex);
end;

function TCustomParamList.GetMBF21Fixed(AIndex: integer): fixed_t;
begin
  result := FList.GetMBF21Fixed(AIndex);
end;

function TCustomParamList.GetBool(AIndex: integer): boolean;
begin
  result := FList.GetBool(AIndex);
end;

function TCustomParamList.GetString(AIndex: integer): string;
begin
  result := FList.GetString(AIndex);
end;

function TCustomParamList.GetEvaluateString(AIndex: integer): string;
begin
  result := FList.GetEvaluatedString(AIndex);
end;

//==============================================================================
//
// SC_EvalString
//
//==============================================================================
class function TCustomParamList.SC_EvalString(const AToken: string): string;
begin
  result := TActorDefParamString.Evaluate(AToken, GetParamRandom);
end;

end.
