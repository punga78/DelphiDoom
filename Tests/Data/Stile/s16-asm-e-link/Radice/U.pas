unit U;

interface

implementation

{$L code.obj}

procedure Run;
asm
  mov eax, 1
end;

function Other: Integer;
begin
  asm
    nop
  end;
end;

end.
