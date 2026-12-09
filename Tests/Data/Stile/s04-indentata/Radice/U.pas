unit U;

interface

implementation

procedure P;
begin
  {$IFDEF DEBUG}
  X := 1;
  {$ELSE}
  X := 2;
  {$ENDIF}
end;

end.
