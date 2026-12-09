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
    /// <summary>Calcola</summary>
    function Compute(Value: Integer; const AOk: string): Integer;
  end;

implementation

function TFoo.Compute(Value: Integer; const AOk: string): Integer;
begin
  Result := Value;
end;

end.
