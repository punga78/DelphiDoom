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

implementation

procedure S_Note(const value: integer);
begin
  s_total := s_total + value;
end;

//==============================================================================
//
// S_Add
//
//==============================================================================
function S_Add(const a, b: integer; const bias: integer): integer;
begin
  Result := a + b + bias;
end;

function S_Sum(const values: TSintValues): integer;
var
  i: integer;
begin
  Result := 0;
  for i := Low(values) to High(values) do
    Result := S_Add(Result, values[i]);
end;

function S_Sum(a, b: integer): integer;
begin
  Result := S_Add(a, b);
end;

procedure S_Swap(var a: integer; var b: integer);
var
  t: integer;
begin
  t := a;
  a := b;
  b := t;
end;

procedure S_Split(const value: integer;
  out high, low: integer; const name: string);
begin
  high := value shr 16;
  low := value and $FFFF;
  S_Note(Length(name));
end;

function S_Count: integer;
begin
  Result := s_total; // S_Count in a comment stays
end;

{$IFNDEF SINTOFF}
procedure S_Reset;
begin
  s_total := 0;
end;
{$ENDIF}

procedure S_Popular(const value: integer);
begin
  S_Note(value);
end;

initialization
  S_Reset;

end.
