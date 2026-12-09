{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit Esempio.Calcolo;

{$I Prova.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Errore del calcolo
  /// </summary>
  ECalcoloError = class(Exception);

  /// <summary>
  ///   Calcola un valore a partire da un nome
  /// </summary>
  TCalcolo = class
  strict private
    FValue: Integer;
    class function Lunghezza(const AName: string): Integer; static;
  public
    /// <summary>
    ///   Costruisce il calcolo
    /// </summary>
    constructor Create(const AName: string);
    /// <summary>
    ///   Somma un valore
    /// </summary>
    function Compute(AValue: Integer): Integer;
    /// <summary>
    ///   Valore corrente
    /// </summary>
    property Value: Integer read FValue;
  end;

implementation

resourcestring
  SNomeVuoto = 'Il nome e'' vuoto';

class function TCalcolo.Lunghezza(const AName: string): Integer;
begin
  Result := Length(AName);
end;

constructor TCalcolo.Create(const AName: string);
var
  LCount: Integer;
begin
  inherited Create;
  if AName = '' then
    raise ECalcoloError.Create(SNomeVuoto);
  LCount := Lunghezza(AName);
  FValue := LCount;
end;

function TCalcolo.Compute(AValue: Integer): Integer;
begin
  try
    Result := AValue + FValue;
  except
    on E: Exception do
      raise;
  end;
end;

  // xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
end.
