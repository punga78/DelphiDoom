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
  if A then begin
    X;
  end
  else begin
    Y;
  end;
  while B do begin
    Z;
  end;
  begin W; end;
end;

end.
