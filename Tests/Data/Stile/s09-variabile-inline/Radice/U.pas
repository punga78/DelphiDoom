{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

procedure Run;

implementation

procedure Run;
begin
  var Total := 0;
  var LOk: Integer := 1;
  for var Index := 0 to 3 do
    Total := Total + Index + LOk;
end;

end.
