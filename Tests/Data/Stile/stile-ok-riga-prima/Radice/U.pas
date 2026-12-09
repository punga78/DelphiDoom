unit U;

interface

implementation

procedure Run;
begin
  // stile-ok: S12, S14 confronto voluto
  if A = nil then begin
    X;
  end;
end;

end.
