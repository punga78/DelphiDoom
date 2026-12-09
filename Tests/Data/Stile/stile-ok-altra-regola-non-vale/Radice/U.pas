unit U;

interface

implementation

procedure Run;
begin
  if A = nil then begin // stile-ok: S12 storico
    X;
  end;
end;

end.
