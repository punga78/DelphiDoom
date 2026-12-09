{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  IFirst = interface
  end;

  TFirst = class(TInterfacedObject, IFirst)
  end;

implementation

end.
