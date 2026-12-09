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
    procedure ButtonClick(Sender: TObject);
    procedure Other(ASender: TObject; Sender: Integer);
  end;

implementation

procedure TFoo.ButtonClick(Sender: TObject);
begin
end;

procedure TFoo.Other(ASender: TObject; Sender: Integer);
begin
end;

end.
