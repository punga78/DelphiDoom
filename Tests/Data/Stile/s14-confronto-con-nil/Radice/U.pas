{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

implementation

procedure Run;
begin
  if Foo = nil then
    Exit;
  if Foo <> nil then
    Exit;
  if nil = Foo then
    Exit;
  Result := (A <> nil) and (B = nil);
end;

end.
