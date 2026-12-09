{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

uses
  System.SysUtils;

implementation

procedure Run;
begin
  raise EFooError.Create('Pippo');
  raise EFooError.CreateFmt('Valore %d', [1]);
  raise Exception.Create('Altro');
  raise EArgumentException.Create('AValue non valido');
end;

end.
