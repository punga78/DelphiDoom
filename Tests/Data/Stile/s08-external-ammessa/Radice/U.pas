{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

function GetTickCount(lpValue: Integer): Cardinal; stdcall; external 'kernel32.dll';

implementation

end.
