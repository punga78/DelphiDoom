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
  strict private
    FOk: Integer;
    Name: string;
  protected
    FProtected, Other: Integer;
  end;

implementation

end.
