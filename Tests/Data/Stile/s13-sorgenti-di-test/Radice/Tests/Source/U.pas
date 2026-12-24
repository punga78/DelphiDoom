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
  public
    constructor Create;
    destructor Destroy; override;
    function Compute(AValue: Integer): Integer;
    class procedure Helper; static;
    property Value: Integer read FValue;
  end;

implementation

end.
