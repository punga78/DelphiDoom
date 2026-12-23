{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a finder without declarations     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeDeclFinder;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Decl.Intf;

type
  /// <summary>IDeclFinder of the tests: there is no declaration; every request is counted</summary>
  TTestD3BackendDeclFinder = class(TInterfacedObject, IDeclFinder)
  strict private
    FRequests: Integer;
  public
    /// <summary>nil</summary>
    function FindType(const AType: Integer; const AName: AnsiString; const AMakeDefault: Boolean = True): IDecl;
    /// <summary>nil</summary>
    function FindDeclWithoutParsing(const AType: Integer; const AName: AnsiString;
      const AMakeDefault: Boolean = True): IDecl;
    /// <summary>0</summary>
    function GetNumDecls(const AType: Integer): Integer;
    /// <summary>nil</summary>
    function DeclByIndex(const AType, AIndex: Integer; const AForceParse: Boolean = True): IDecl;
    /// <summary>The requests so far</summary>
    property Requests: Integer read FRequests;
  end;

implementation

{ TTestD3BackendDeclFinder }

function TTestD3BackendDeclFinder.FindType(const AType: Integer; const AName: AnsiString;
  const AMakeDefault: Boolean): IDecl;
begin
  Inc(FRequests);
  Result := nil;
end;

function TTestD3BackendDeclFinder.FindDeclWithoutParsing(const AType: Integer; const AName: AnsiString;
  const AMakeDefault: Boolean): IDecl;
begin
  Inc(FRequests);
  Result := nil;
end;

function TTestD3BackendDeclFinder.GetNumDecls(const AType: Integer): Integer;
begin
  Inc(FRequests);
  Result := 0;
end;

function TTestD3BackendDeclFinder.DeclByIndex(const AType, AIndex: Integer; const AForceParse: Boolean): IDecl;
begin
  Inc(FRequests);
  Result := nil;
end;

end.
