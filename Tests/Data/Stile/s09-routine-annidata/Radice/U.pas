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
  LValue: Integer;

  procedure Inner;
  var
    Nested: Integer;
  begin
    Nested := 1;
  end;

begin
  LValue := 0;
  Inner;
end;

end.
