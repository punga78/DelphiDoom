{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  /// <summary>Contenitore</summary>
  TBox<T: class, constructor> = class
  strict private
    FItems: TArray<T>;
  public
    /// <summary>Crea</summary>
    constructor Create;
    /// <summary>Somma</summary>
    class operator Add(const ALeft, ARight: TBox<T>): TBox<T>;
    /// <summary>Elemento</summary>
    function Get<TItem>(AIndex: Integer): TItem;
  end;

implementation

constructor TBox<T>.Create;
begin
  inherited Create;
end;

class operator TBox<T>.Add(const ALeft, ARight: TBox<T>): TBox<T>;
begin
  Result := ALeft;
end;

function TBox<T>.Get<TItem>(AIndex: Integer): TItem;
var
  LItem: TItem;
begin
  Result := LItem;
end;

end.
