{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  TFoo = class
  public
    procedure Run;
  end;

implementation

procedure TFoo.Run;
var
  Count: Integer;
begin
  Count := 1;
end;

end.
