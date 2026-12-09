{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  TCounter = record
  strict private
    Value: Integer;
    FOk: Integer;
  public
    Visible: Integer;
  end;

implementation

end.
