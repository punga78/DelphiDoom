{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  /// <summary>Esempio</summary>
  TFoo = class
  public
    /// solo un commento
    procedure Run;
    // <summary>commento semplice</summary>
    procedure Walk;
  end;

implementation

end.
