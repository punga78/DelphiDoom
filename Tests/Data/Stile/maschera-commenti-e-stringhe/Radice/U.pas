unit U;

interface

implementation

{ except end
  if A then begin
  raise EFoo.Create('x');
  if A = nil then }
(* asm
   {$IFDEF X}
   FFoo = nil *)
procedure Run;
begin
  S := 'if A = nil then begin except end asm {$IFDEF X}';
  T := 'it''s ''asm'' = nil';
  // asm  if A = nil then begin	TAB nel commento
end;

end.
