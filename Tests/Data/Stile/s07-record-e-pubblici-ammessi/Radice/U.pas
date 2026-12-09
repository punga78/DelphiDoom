{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  TData = record
    Count: Integer;
    Name: string;
  end;

  TFoo = class
  strict private
    FCount: Integer;
  public
    Visible: Integer;
    property Count: Integer read FCount;
  end;

implementation

end.
