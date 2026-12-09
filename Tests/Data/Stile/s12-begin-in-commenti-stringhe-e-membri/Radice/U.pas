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
  // if A then begin
  S := 'then begin';
  { do begin }
  (* else begin *)
  Rect.Begin := 1;
  BeginUpdate;
end;

end.
