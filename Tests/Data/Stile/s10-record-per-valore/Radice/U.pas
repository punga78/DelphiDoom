{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  TPair = record
    A, B: Integer;
  end;

procedure Run(APair: TPair; const AOther: TPair; AArea: TRect);

implementation

end.
