{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

const
  Empty: Pointer = nil;

var
  GFoo: TObject = nil;
  GMap: System.PByte = nil;
  GList: TList<TObject> = nil;

procedure Run(AObject: TObject = nil; ALines: TStrings = nil);

implementation

procedure Run(AObject: TObject = nil; ALines: TStrings = nil);
begin
  FFoo := nil;
  if Assigned(FFoo) then
    FFoo := nil;
end;

end.
