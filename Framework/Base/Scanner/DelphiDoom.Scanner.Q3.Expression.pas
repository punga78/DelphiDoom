{******************************************************************************}
{                                                                              }
{  DelphiDoom: scanner library - TQ3ExpressionEvaluator, the expressions of    }
{  #if, #elif, #eval and $evalint of the precompiler of Quake III Arena        }
{                                                                              }
{  Port of the Quake III Arena GPL Source Code (id Software), code\botlib\     }
{  l_precomp.c (PC_OperatorPriority, PC_EvaluateTokens). Copyright (C)         }
{  1999-2005 Id Software, Inc. Licensed under the GNU General Public License,  }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 no project include: it would change the compiler directives of the unit
unit DelphiDoom.Scanner.Q3.Expression;

{$Q-}
{$R-}

interface

uses
  DelphiDoom.Scanner.Q3.Types, DelphiDoom.Scanner.Q3.TokenNode, DelphiDoom.Scanner.Q3.DefineHash;

type
  /// <summary>Where the evaluator reports an error (SourceError of the source)</summary>
  TQ3ExpressionError = reference to procedure(const AMessage: AnsiString);

  /// <summary>
  ///   Evaluates a chain of tokens with the 32 bit signed integers and the doubles of the C (both are
  ///   computed, the caller picks one), 64 values and 64 operators at most
  /// </summary>
  TQ3ExpressionEvaluator = class sealed
    strict private
      class function ShiftRightSigned(const AValue, ACount: Integer): Integer; static;
      class function BoolToInt(const AValue: Boolean): Integer; static; inline;
      class function BoolToFloat(const AValue: Boolean): Double; static; inline;
  public
    /// <summary>PC_OperatorPriority</summary>
    class function OperatorPriority(const AOperator: Integer): Integer; static;
    /// <summary>
    ///   PC_EvaluateTokens. Both results are zero when it returns False. Differences from the C, which reads a
    ///   null pointer there: a "defined" with nothing after it, and a binary operator without its second
    ///   value after "++" or "--", are errors
    /// </summary>
    class function Evaluate(const AHash: TQ3DefineHash; const ATokens: TQ3TokenNode; const AInteger: Boolean;
      const AOnError: TQ3ExpressionError; out AIntValue: Integer; out AFloatValue: Double): Boolean; static;
  end;

implementation

const
  MAX_VALUES = 64;
  MAX_OPERATORS = 64;

type
  TOperatorEntry = record
    Operator: Integer;
    Priority: Integer;
    Parentheses: Integer;
    Prev: Integer;
    Next: Integer;
  end;

  TValueEntry = record
    IntValue: Integer;
    FloatValue: Double;
    Parentheses: Integer;
    Prev: Integer;
    Next: Integer;
  end;

class function TQ3ExpressionEvaluator.ShiftRightSigned(const AValue, ACount: Integer): Integer;
var
  LCount: Integer;
begin
  // sar with the count of the processor (modulo 32)
  LCount := ACount and 31;
  if AValue >= 0 then
    Result := AValue shr LCount
  else
    Result := not ((not AValue) shr LCount);
end;

class function TQ3ExpressionEvaluator.BoolToInt(const AValue: Boolean): Integer;
begin
  if AValue then
    Result := 1
  else
    Result := 0;
end;

class function TQ3ExpressionEvaluator.BoolToFloat(const AValue: Boolean): Double;
begin
  if AValue then
    Result := 1
  else
    Result := 0;
end;

{ TQ3ExpressionEvaluator }

class function TQ3ExpressionEvaluator.OperatorPriority(const AOperator: Integer): Integer;
begin
  case AOperator of
    P_MUL, P_DIV, P_MOD: Result := 15;
    P_ADD, P_SUB: Result := 14;
    P_LOGIC_AND: Result := 7;
    P_LOGIC_OR: Result := 6;
    P_LOGIC_GEQ, P_LOGIC_LEQ: Result := 12;
    P_LOGIC_EQ, P_LOGIC_UNEQ: Result := 11;
    P_LOGIC_NOT: Result := 16;
    P_LOGIC_GREATER, P_LOGIC_LESS: Result := 12;
    P_RSHIFT, P_LSHIFT: Result := 13;
    P_BIN_AND: Result := 10;
    P_BIN_OR: Result := 8;
    P_BIN_XOR: Result := 9;
    P_BIN_NOT: Result := 16;
    P_COLON, P_QUESTIONMARK: Result := 5;
  else
    Result := 0;
  end;
end;

class function TQ3ExpressionEvaluator.Evaluate(const AHash: TQ3DefineHash; const ATokens: TQ3TokenNode;
  const AInteger: Boolean; const AOnError: TQ3ExpressionError; out AIntValue: Integer;
  out AFloatValue: Double): Boolean;
var
  LOperators: array[0..MAX_OPERATORS - 1] of TOperatorEntry;
  LValues: array[0..MAX_VALUES - 1] of TValueEntry;
  LNumOperators: Integer;
  LNumValues: Integer;
  LFirstOperator: Integer;
  LLastOperator: Integer;
  LFirstValue: Integer;
  LLastValue: Integer;
  LNode: TQ3TokenNode;
  LBrace: Boolean;
  LParentheses: Integer;
  LError: Boolean;
  LLastWasValue: Boolean;
  LNegativeValue: Boolean;
  LQuestMarkIntValue: Integer;
  LQuestMarkFloatValue: Double;
  LGotQuestMarkValue: Boolean;
  LOperatorIndex: Integer;
  LValueIndex: Integer;
  LFirstIndex: Integer;
  LSecondIndex: Integer;
  LCurrent: Integer;

  procedure Fail(const AMessage: AnsiString);
  begin
    AOnError(AMessage);
    LError := True;
  end;

  // AllocValue and the links of a new value at the end of the list
  function NewValue(const AInt: Integer; const AFloat: Double): Boolean;
  begin
    if LNumValues >= MAX_VALUES then
    begin
      Fail('out of value space'#10);
      Exit(False);
    end;
    LCurrent := LNumValues;
    Inc(LNumValues);
    LValues[LCurrent].IntValue := AInt;
    LValues[LCurrent].FloatValue := AFloat;
    LValues[LCurrent].Parentheses := LParentheses;
    LValues[LCurrent].Next := -1;
    LValues[LCurrent].Prev := LLastValue;
    if LLastValue <> -1 then
      LValues[LLastValue].Next := LCurrent
    else
      LFirstValue := LCurrent;
    LLastValue := LCurrent;
    Result := True;
  end;

  procedure HandleName;
  begin
    if LLastWasValue or LNegativeValue then
    begin
      Fail('syntax error in #if/#elif');
      Exit;
    end;
    if LNode.Token.Text <> 'defined' then
    begin
      Fail('undefined name ' + LNode.Token.Text + ' in #if/#elif');
      Exit;
    end;
    LNode := LNode.Next;
    if Assigned(LNode) and (LNode.Token.Text = '(') then
    begin
      LBrace := True;
      LNode := LNode.Next;
    end;
    if (not Assigned(LNode)) or (LNode.Token.TokenType <> TT_NAME) then
    begin
      Fail('defined without name in #if/#elif');
      Exit;
    end;
    if Assigned(AHash.Find(LNode.Token.Text)) then
    begin
      if not NewValue(1, 1) then
        Exit;
    end
    else if not NewValue(0, 0) then
      Exit;
    if LBrace then
    begin
      LNode := LNode.Next;
      if (not Assigned(LNode)) or (LNode.Token.Text <> ')') then
      begin
        Fail('defined without ) in #if/#elif');
        Exit;
      end;
    end;
    LBrace := False;
    // defined() creates a value
    LLastWasValue := True;
  end;

  procedure HandleNumber;
  begin
    if LLastWasValue then
    begin
      Fail('syntax error in #if/#elif');
      Exit;
    end;
    if LNegativeValue then
    begin
      if not NewValue(-Integer(LNode.Token.IntValue), -LNode.Token.FloatValue.ToDouble) then
        Exit;
    end
    else if not NewValue(Integer(LNode.Token.IntValue), LNode.Token.FloatValue.ToDouble) then
      Exit;
    // last token was a value
    LLastWasValue := True;
    LNegativeValue := False;
  end;

  procedure AddOperator(const AOperator: Integer);
  begin
    if LNumOperators >= MAX_OPERATORS then
    begin
      Fail('out of operator space'#10);
      Exit;
    end;
    LOperatorIndex := LNumOperators;
    Inc(LNumOperators);
    LOperators[LOperatorIndex].Operator := AOperator;
    LOperators[LOperatorIndex].Priority := OperatorPriority(AOperator);
    LOperators[LOperatorIndex].Parentheses := LParentheses;
    LOperators[LOperatorIndex].Next := -1;
    LOperators[LOperatorIndex].Prev := LLastOperator;
    if LLastOperator <> -1 then
      LOperators[LLastOperator].Next := LOperatorIndex
    else
      LFirstOperator := LOperatorIndex;
    LLastOperator := LOperatorIndex;
    LLastWasValue := False;
  end;

  procedure HandlePunctuation;
  var
    LSubtype: Integer;
  begin
    if LNegativeValue then
    begin
      Fail('misplaced minus sign in #if/#elif');
      Exit;
    end;
    LSubtype := LNode.Token.Subtype;
    if LSubtype = P_PARENTHESESOPEN then
    begin
      Inc(LParentheses);
      Exit;
    end
    else if LSubtype = P_PARENTHESESCLOSE then
    begin
      Dec(LParentheses);
      if LParentheses < 0 then
        Fail('too many ) in #if/#elsif');
      Exit;
    end;
    // invalid operators on floating point values
    if not AInteger then
      if (LSubtype = P_BIN_NOT) or (LSubtype = P_MOD) or (LSubtype = P_RSHIFT) or (LSubtype = P_LSHIFT) or
        (LSubtype = P_BIN_AND) or (LSubtype = P_BIN_OR) or (LSubtype = P_BIN_XOR) then
      begin
        Fail('illigal operator ' + LNode.Token.Text + ' on floating point operands'#10);
        Exit;
      end;
    case LSubtype of
      P_LOGIC_NOT, P_BIN_NOT:
        if LLastWasValue then
          Fail('! or ~ after value in #if/#elif');
      P_INC, P_DEC:
        AOnError('++ or -- used in #if/#elif');
      P_SUB:
        if not LLastWasValue then
          LNegativeValue := True;
      P_MUL, P_DIV, P_MOD, P_ADD, P_LOGIC_AND, P_LOGIC_OR, P_LOGIC_GEQ, P_LOGIC_LEQ, P_LOGIC_EQ, P_LOGIC_UNEQ,
        P_LOGIC_GREATER, P_LOGIC_LESS, P_RSHIFT, P_LSHIFT, P_BIN_AND, P_BIN_OR, P_BIN_XOR, P_COLON,
        P_QUESTIONMARK:
        if not LLastWasValue then
          Fail('operator ' + LNode.Token.Text + ' after operator in #if/#elif');
    else
      Fail('invalid operator ' + LNode.Token.Text + ' in #if/#elif');
    end;
    if (not LError) and (not LNegativeValue) then
      AddOperator(LSubtype);
  end;

begin
  LNumOperators := 0;
  LNumValues := 0;
  LFirstOperator := -1;
  LLastOperator := -1;
  LFirstValue := -1;
  LLastValue := -1;
  LBrace := False;
  LParentheses := 0;
  LError := False;
  LLastWasValue := False;
  LNegativeValue := False;
  AIntValue := 0;
  AFloatValue := 0;
  LNode := ATokens;
  while Assigned(LNode) do
  begin
    case LNode.Token.TokenType of
      TT_NAME: HandleName;
      TT_NUMBER: HandleNumber;
      TT_PUNCTUATION: HandlePunctuation;
    else
      Fail('unknown ' + LNode.Token.Text + ' in #if/#elif');
    end;
    if LError then
      Break;
    LNode := LNode.Next;
  end;
  if not LError then
  begin
    if not LLastWasValue then
      Fail('trailing operator in #if/#elif')
    else if LParentheses <> 0 then
      Fail('too many ( in #if/#elif');
  end;
  LGotQuestMarkValue := False;
  LQuestMarkIntValue := 0;
  LQuestMarkFloatValue := 0;
  // while there are operators
  while (not LError) and (LFirstOperator <> -1) do
  begin
    LValueIndex := LFirstValue;
    LOperatorIndex := LFirstOperator;
    while LOperators[LOperatorIndex].Next <> -1 do
    begin
      // if the current operator is nested deeper in parentheses than the next operator
      if LOperators[LOperatorIndex].Parentheses > LOperators[LOperators[LOperatorIndex].Next].Parentheses then
        Break;
      // nested equally deep: the priority of the current operator is equal or higher
      if LOperators[LOperatorIndex].Parentheses = LOperators[LOperators[LOperatorIndex].Next].Parentheses then
        if LOperators[LOperatorIndex].Priority >= LOperators[LOperators[LOperatorIndex].Next].Priority then
          Break;
      // if the arity of the operator isn't equal to 1
      if (LOperators[LOperatorIndex].Operator <> P_LOGIC_NOT) and
        (LOperators[LOperatorIndex].Operator <> P_BIN_NOT) then
        LValueIndex := LValues[LValueIndex].Next;
      // if there's no value or no next value
      if LValueIndex = -1 then
      begin
        Fail('mising values in #if/#elif');
        Break;
      end;
      LOperatorIndex := LOperators[LOperatorIndex].Next;
    end;
    if LError then
      Break;
    LFirstIndex := LValueIndex;
    LSecondIndex := LValues[LValueIndex].Next;
    if (LSecondIndex = -1) and
      (LOperators[LOperatorIndex].Operator <> P_LOGIC_NOT) and (LOperators[LOperatorIndex].Operator <> P_BIN_NOT) and
      (LOperators[LOperatorIndex].Operator <> P_QUESTIONMARK) then
    begin
      Fail('mising values in #if/#elif');
      Break;
    end;
    case LOperators[LOperatorIndex].Operator of
      P_LOGIC_NOT:
        begin
          LValues[LFirstIndex].IntValue := BoolToInt(LValues[LFirstIndex].IntValue = 0);
          LValues[LFirstIndex].FloatValue := BoolToFloat(LValues[LFirstIndex].FloatValue = 0);
        end;
      P_BIN_NOT:
        LValues[LFirstIndex].IntValue := not LValues[LFirstIndex].IntValue;
      P_MUL:
        begin
          LValues[LFirstIndex].IntValue := LValues[LFirstIndex].IntValue * LValues[LSecondIndex].IntValue;
          LValues[LFirstIndex].FloatValue := LValues[LFirstIndex].FloatValue * LValues[LSecondIndex].FloatValue;
        end;
      P_DIV:
        if (LValues[LSecondIndex].IntValue = 0) or (LValues[LSecondIndex].FloatValue = 0) then
          Fail('divide by zero in #if/#elif'#10)
        else
        begin
          LValues[LFirstIndex].IntValue :=
            Integer(Int64(LValues[LFirstIndex].IntValue) div Int64(LValues[LSecondIndex].IntValue));
          LValues[LFirstIndex].FloatValue := LValues[LFirstIndex].FloatValue / LValues[LSecondIndex].FloatValue;
        end;
      P_MOD:
        if LValues[LSecondIndex].IntValue = 0 then
          Fail('divide by zero in #if/#elif'#10)
        else
          LValues[LFirstIndex].IntValue :=
            Integer(Int64(LValues[LFirstIndex].IntValue) mod Int64(LValues[LSecondIndex].IntValue));
      P_ADD:
        begin
          LValues[LFirstIndex].IntValue := LValues[LFirstIndex].IntValue + LValues[LSecondIndex].IntValue;
          LValues[LFirstIndex].FloatValue := LValues[LFirstIndex].FloatValue + LValues[LSecondIndex].FloatValue;
        end;
      P_SUB:
        begin
          LValues[LFirstIndex].IntValue := LValues[LFirstIndex].IntValue - LValues[LSecondIndex].IntValue;
          LValues[LFirstIndex].FloatValue := LValues[LFirstIndex].FloatValue - LValues[LSecondIndex].FloatValue;
        end;
      P_LOGIC_AND:
        begin
          LValues[LFirstIndex].IntValue :=
            BoolToInt((LValues[LFirstIndex].IntValue <> 0) and (LValues[LSecondIndex].IntValue <> 0));
          LValues[LFirstIndex].FloatValue :=
            BoolToFloat((LValues[LFirstIndex].FloatValue <> 0) and (LValues[LSecondIndex].FloatValue <> 0));
        end;
      P_LOGIC_OR:
        begin
          LValues[LFirstIndex].IntValue :=
            BoolToInt((LValues[LFirstIndex].IntValue <> 0) or (LValues[LSecondIndex].IntValue <> 0));
          LValues[LFirstIndex].FloatValue :=
            BoolToFloat((LValues[LFirstIndex].FloatValue <> 0) or (LValues[LSecondIndex].FloatValue <> 0));
        end;
      P_LOGIC_GEQ:
        begin
          LValues[LFirstIndex].IntValue := BoolToInt(LValues[LFirstIndex].IntValue >= LValues[LSecondIndex].IntValue);
          LValues[LFirstIndex].FloatValue :=
            BoolToFloat(LValues[LFirstIndex].FloatValue >= LValues[LSecondIndex].FloatValue);
        end;
      P_LOGIC_LEQ:
        begin
          LValues[LFirstIndex].IntValue := BoolToInt(LValues[LFirstIndex].IntValue <= LValues[LSecondIndex].IntValue);
          LValues[LFirstIndex].FloatValue :=
            BoolToFloat(LValues[LFirstIndex].FloatValue <= LValues[LSecondIndex].FloatValue);
        end;
      P_LOGIC_EQ:
        begin
          LValues[LFirstIndex].IntValue := BoolToInt(LValues[LFirstIndex].IntValue = LValues[LSecondIndex].IntValue);
          LValues[LFirstIndex].FloatValue :=
            BoolToFloat(LValues[LFirstIndex].FloatValue = LValues[LSecondIndex].FloatValue);
        end;
      P_LOGIC_UNEQ:
        begin
          LValues[LFirstIndex].IntValue := BoolToInt(LValues[LFirstIndex].IntValue <> LValues[LSecondIndex].IntValue);
          LValues[LFirstIndex].FloatValue :=
            BoolToFloat(LValues[LFirstIndex].FloatValue <> LValues[LSecondIndex].FloatValue);
        end;
      P_LOGIC_GREATER:
        begin
          LValues[LFirstIndex].IntValue := BoolToInt(LValues[LFirstIndex].IntValue > LValues[LSecondIndex].IntValue);
          LValues[LFirstIndex].FloatValue :=
            BoolToFloat(LValues[LFirstIndex].FloatValue > LValues[LSecondIndex].FloatValue);
        end;
      P_LOGIC_LESS:
        begin
          LValues[LFirstIndex].IntValue := BoolToInt(LValues[LFirstIndex].IntValue < LValues[LSecondIndex].IntValue);
          LValues[LFirstIndex].FloatValue :=
            BoolToFloat(LValues[LFirstIndex].FloatValue < LValues[LSecondIndex].FloatValue);
        end;
      P_RSHIFT:
        LValues[LFirstIndex].IntValue :=
          ShiftRightSigned(LValues[LFirstIndex].IntValue, LValues[LSecondIndex].IntValue);
      P_LSHIFT:
        LValues[LFirstIndex].IntValue := LValues[LFirstIndex].IntValue shl (LValues[LSecondIndex].IntValue and 31);
      P_BIN_AND:
        LValues[LFirstIndex].IntValue := LValues[LFirstIndex].IntValue and LValues[LSecondIndex].IntValue;
      P_BIN_OR:
        LValues[LFirstIndex].IntValue := LValues[LFirstIndex].IntValue or LValues[LSecondIndex].IntValue;
      P_BIN_XOR:
        LValues[LFirstIndex].IntValue := LValues[LFirstIndex].IntValue xor LValues[LSecondIndex].IntValue;
      P_COLON:
        if not LGotQuestMarkValue then
          Fail(': without ? in #if/#elif')
        else
        begin
          if AInteger then
          begin
            if LQuestMarkIntValue = 0 then
              LValues[LFirstIndex].IntValue := LValues[LSecondIndex].IntValue;
          end
          else if LQuestMarkFloatValue = 0 then
            LValues[LFirstIndex].FloatValue := LValues[LSecondIndex].FloatValue;
          LGotQuestMarkValue := False;
        end;
      P_QUESTIONMARK:
        if LGotQuestMarkValue then
          Fail('? after ? in #if/#elif')
        else
        begin
          LQuestMarkIntValue := LValues[LFirstIndex].IntValue;
          LQuestMarkFloatValue := LValues[LFirstIndex].FloatValue;
          LGotQuestMarkValue := True;
        end;
    end;
    if LError then
      Break;
    // if not an operator with arity 1
    if (LOperators[LOperatorIndex].Operator <> P_LOGIC_NOT) and (LOperators[LOperatorIndex].Operator <> P_BIN_NOT) then
    begin
      // remove the second value if not question mark operator
      if LOperators[LOperatorIndex].Operator <> P_QUESTIONMARK then
        LValueIndex := LValues[LValueIndex].Next;
      if LValues[LValueIndex].Prev <> -1 then
        LValues[LValues[LValueIndex].Prev].Next := LValues[LValueIndex].Next
      else
        LFirstValue := LValues[LValueIndex].Next;
      if LValues[LValueIndex].Next <> -1 then
        LValues[LValues[LValueIndex].Next].Prev := LValues[LValueIndex].Prev
      else
        LLastValue := LValues[LValueIndex].Prev;
    end;
    // remove the operator
    if LOperators[LOperatorIndex].Prev <> -1 then
      LOperators[LOperators[LOperatorIndex].Prev].Next := LOperators[LOperatorIndex].Next
    else
      LFirstOperator := LOperators[LOperatorIndex].Next;
    if LOperators[LOperatorIndex].Next <> -1 then
      LOperators[LOperators[LOperatorIndex].Next].Prev := LOperators[LOperatorIndex].Prev
    else
      LLastOperator := LOperators[LOperatorIndex].Prev;
  end;
  if LFirstValue <> -1 then
  begin
    AIntValue := LValues[LFirstValue].IntValue;
    AFloatValue := LValues[LFirstValue].FloatValue;
  end;
  if not LError then
    Exit(True);
  AIntValue := 0;
  AFloatValue := 0;
  Result := False;
end;

end.
