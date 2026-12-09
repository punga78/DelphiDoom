unit U;

interface

implementation

procedure P;
begin
  // {$IFDEF DEBUG}
  S := '{$IFDEF DEBUG}';
  { {$ENDIF} }
end;

end.
