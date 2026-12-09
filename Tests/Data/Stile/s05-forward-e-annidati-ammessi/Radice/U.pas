{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  TFirst = class;

  /// <summary>Unica</summary>
  TFirst = class
  strict private
    type
      TInner = record
        X: Integer;
      end;
      TInnerClass = class
      end;
  end;

  TFirstClass = class of TFirst;

implementation

end.
