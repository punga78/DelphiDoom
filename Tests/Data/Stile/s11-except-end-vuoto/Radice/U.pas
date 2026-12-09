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
  end;
  try
    DoIt;
  except
    // ignorato
  end;
end;

end.
