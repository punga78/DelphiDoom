unit U;

interface

type
  TFoo = class
  public
{$IFDEF CPUX86}
    procedure Run(first: Integer);
{$ELSE}
    procedure Run(second: Integer);
{$ENDIF}
  end;

implementation

{$IFDEF CPUX86}
procedure TFoo.Run(first: Integer);
{$ELSE}
procedure TFoo.Run(second: Integer);
{$ENDIF}
var
  Value: Integer;
begin
  Value := 1;
end;

end.
