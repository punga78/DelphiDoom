{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

implementation

procedure Run;
begin
  try
    DoIt;
  except
    on E: Exception do
      Log(E.Message);
  end;
  try
    DoIt;
  except
    raise;
  end;
end;

end.
