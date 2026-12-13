unit SintOmonimo;

interface

procedure RunHomonym;

implementation

uses
  SintDelega;

// a routine of this unit with the same name as one of SintDelega
procedure S_Reset;
begin
  s_total := 1;
end;

procedure RunHomonym;
begin
  S_Reset;
end;

end.
