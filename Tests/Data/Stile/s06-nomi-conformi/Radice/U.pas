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

type
  EFooError = class(Exception)
  end;

  IFoo = interface
  end;

  TFoo = class(TInterfacedObject, IFoo)
  end;

  TFooRecord = record
    A: Integer;
  end;

  TBox<T> = class
  end;

implementation

end.
