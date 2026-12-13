unit SintDelega;

// Synthetic unit for Tools\Verifica\247\Prova-Delega.ps1 (issue #266): not part of any project.

interface

type
  TSintValues = array[0..3] of integer;

//==============================================================================
//
// S_Add
//
//==============================================================================
function S_Add(const a, b: integer; const bias: integer = 0): integer;

//==============================================================================
//
// S_Sum
//
//==============================================================================
function S_Sum(const values: TSintValues): integer; overload;

function S_Sum(a, b: integer): integer; overload;

procedure S_Swap(var a: integer; var b: integer);

procedure S_Split(const value: integer;
  out high, low: integer; const name: string = 'a;b = (c)');

function S_Count: integer;

{$IFNDEF SINTOFF}
procedure S_Reset;
{$ENDIF}

procedure S_Popular(const value: integer);

var
  s_total: integer;

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface. The old names stay in the interface as one line delegates
  /// </summary>
  TSintRoutines = class sealed
  public
    class function S_Add(const a, b: integer; const bias: integer = 0): integer; static;
    class function S_Sum(const values: TSintValues): integer; overload; static;
    class function S_Sum(a, b: integer): integer; overload; static;
    class procedure S_Swap(var a: integer; var b: integer); static;
    class procedure S_Split(const value: integer;
      out high, low: integer; const name: string = 'a;b = (c)'); static;
    class function S_Count: integer; static;
{$IFNDEF SINTOFF}
    class procedure S_Reset; static;
{$ENDIF}
    class procedure S_Popular(const value: integer); static;
  end;


implementation

function S_Add(const a, b: integer; const bias: integer): integer;
begin
  Result := TSintRoutines.S_Add(a, b, bias);
end;

function S_Sum(const values: TSintValues): integer;
begin
  Result := TSintRoutines.S_Sum(values);
end;

function S_Sum(a, b: integer): integer;
begin
  Result := TSintRoutines.S_Sum(a, b);
end;

procedure S_Swap(var a: integer; var b: integer);
begin
  TSintRoutines.S_Swap(a, b);
end;

procedure S_Split(const value: integer; out high, low: integer; const name: string);
begin
  TSintRoutines.S_Split(value, high, low, name);
end;

function S_Count: integer;
begin
  Result := TSintRoutines.S_Count;
end;

{$IFNDEF SINTOFF}
procedure S_Reset;
begin
  TSintRoutines.S_Reset;
end;

{$ENDIF}
procedure S_Popular(const value: integer);
begin
  TSintRoutines.S_Popular(value);
end;

procedure S_Note(const value: integer);
begin
  s_total := s_total + value;
end;

//==============================================================================
//
// S_Add
//
//==============================================================================
class function TSintRoutines.S_Add(const a, b: integer; const bias: integer): integer;
begin
  Result := a + b + bias;
end;

class function TSintRoutines.S_Sum(const values: TSintValues): integer;
var
  i: integer;
begin
  Result := 0;
  for i := Low(values) to High(values) do
    Result := S_Add(Result, values[i]);
end;

class function TSintRoutines.S_Sum(a, b: integer): integer;
begin
  Result := S_Add(a, b);
end;

class procedure TSintRoutines.S_Swap(var a: integer; var b: integer);
var
  t: integer;
begin
  t := a;
  a := b;
  b := t;
end;

class procedure TSintRoutines.S_Split(const value: integer;
  out high, low: integer; const name: string);
begin
  high := value shr 16;
  low := value and $FFFF;
  S_Note(Length(name));
end;

class function TSintRoutines.S_Count: integer;
begin
  Result := s_total; // S_Count in a comment stays
end;

{$IFNDEF SINTOFF}
class procedure TSintRoutines.S_Reset;
begin
  s_total := 0;
end;
{$ENDIF}

class procedure TSintRoutines.S_Popular(const value: integer);
begin
  S_Note(value);
end;

initialization
  TSintRoutines.S_Reset;

end.
