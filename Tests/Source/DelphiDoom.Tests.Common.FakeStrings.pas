{******************************************************************************}
{                                                                              }
{  DelphiDoom: the fake TDStrings of the tests of d_delphi                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Common.FakeStrings;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Generics.Collections,
  d_delphi;

type
  /// <summary>The smallest TDStrings: it leaves to the base class everything that the base class can do</summary>
  TFakeStrings = class(TDStrings)
  strict private
    FItems: TList<string>;
  protected
    function Get(AIndex: Integer): string; override;
    function GetCount: Integer; override;
  public
    /// <summary>Starts with no lines</summary>
    constructor Create;
    destructor Destroy; override;
    procedure Clear; override;
    procedure Delete(AIndex: Integer); override;
    procedure Insert(AIndex: Integer; const AText: string); override;
  end;

implementation

constructor TFakeStrings.Create;
begin
  inherited Create;
  FItems := TList<string>.Create;
end;

destructor TFakeStrings.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TFakeStrings.Clear;
begin
  FItems.Clear;
end;

procedure TFakeStrings.Delete(AIndex: Integer);
begin
  FItems.Delete(AIndex);
end;

function TFakeStrings.Get(AIndex: Integer): string;
begin
  Result := FItems[AIndex];
end;

function TFakeStrings.GetCount: Integer;
begin
  Result := FItems.Count;
end;

procedure TFakeStrings.Insert(AIndex: Integer; const AText: string);
begin
  FItems.Insert(AIndex, AText);
end;

end.
