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

resourcestring
  SPippo = 'Pippo';

implementation

procedure Run(const AValue: TObject);
begin
  if not Assigned(AValue) then
    raise EArgumentNilException.Create('AValue');
  if AValue = nil then
    raise EArgumentOutOfRangeException.Create('AValue');
  raise EFooError.Create(SPippo);
  raise EFooError.CreateFmt(SPippo, [1]);
  raise EFooError.Create(Format('x %d', [1]));
  raise;
  raise AValue as Exception;
end;

end.
