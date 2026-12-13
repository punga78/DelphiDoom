unit SintChiamante;

interface

procedure RunCaller;

implementation

uses
  SintDelega;

type
  TSintProc = procedure(var a: integer; var b: integer);

procedure RunCaller;
var
  x, y: integer;
  swap: TSintProc;
  text: string;
begin
  // S_Add in a comment must stay, { S_Swap } too
  text := 'S_Add(1, 2)';
  x := TSintRoutines.S_Add(1, 2) + TSintRoutines.S_Add(3, 4, Length(text)) + TSintRoutines.S_Sum(1, 2);
  y := S_Count;
  swap := @TSintRoutines.S_Swap;
  swap(x, y);
  TSintRoutines.S_Split(x, x, y);
  S_Popular(x);
  S_Reset;
end;

end.
