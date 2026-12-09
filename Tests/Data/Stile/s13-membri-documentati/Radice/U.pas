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
  strict private
    FValue: Integer;
    function Hidden: Integer;
  protected
    procedure Inner;
  public
    /// <summary>
    ///   Costruisce
    /// </summary>
    constructor Create;
    /// <inheritdoc/>
    function Compute(AValue: Integer): Integer;
    /// <summary>Valore</summary>
    [Obsolete]
    class procedure Helper; static;
    /// <summary>Valore</summary>
    property Value: Integer read FValue;
  end;

implementation

end.
