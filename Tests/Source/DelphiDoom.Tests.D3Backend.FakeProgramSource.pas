{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - programs in memory                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeProgramSource;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.D3Backend.ProgramSource.Intf;

type
  /// <summary>ID3ProgramSource on files added by the test; it counts the reads</summary>
  TTestD3FakeProgramSource = class(TInterfacedObject, ID3ProgramSource)
  strict private
    FFiles: TDictionary<AnsiString, TBytes>;
    FReads: Integer;
  public
    /// <summary>No file</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds (or replaces) the file with the bytes of the text</summary>
    procedure Add(const APath, AText: AnsiString);
    /// <summary>The bytes of the file; False if it was not added</summary>
    function ReadFile(const APath: AnsiString; out AData: TBytes): Boolean;
    /// <summary>The calls of ReadFile</summary>
    property Reads: Integer read FReads;
  end;

implementation

{ TTestD3FakeProgramSource }

constructor TTestD3FakeProgramSource.Create;
begin
  inherited Create;
  FFiles := TDictionary<AnsiString, TBytes>.Create;
end;

destructor TTestD3FakeProgramSource.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

procedure TTestD3FakeProgramSource.Add(const APath, AText: AnsiString);
var
  LData: TBytes;
begin
  SetLength(LData, Length(AText));
  if Length(AText) > 0 then
    Move(AText[1], LData[0], Length(AText));
  FFiles.AddOrSetValue(APath, LData);
end;

function TTestD3FakeProgramSource.ReadFile(const APath: AnsiString; out AData: TBytes): Boolean;
begin
  Inc(FReads);
  Result := FFiles.TryGetValue(APath, AData);
end;

end.
