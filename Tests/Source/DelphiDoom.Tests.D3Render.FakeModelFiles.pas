{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 render world - the files of the models in    }
{  memory                                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.FakeModelFiles;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Models.Source.Intf;

type
  /// <summary>The files of the models in memory: a name gives its bytes; the names asked are counted</summary>
  TD3FakeModelFiles = class(TInterfacedObject, IModelFileSource)
  strict private
    FFiles: TDictionary<string, AnsiString>;
    FReads: Integer;
  public
    /// <summary>No file</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Puts the bytes of a disk file under a name</summary>
    procedure AddFromDisk(const AName, AFileName: string);
    /// <summary>The bytes of the name; false when it is not there</summary>
    function ReadFile(const AName: AnsiString; out AData: AnsiString; out ATimeStamp: Int64): Boolean;
    /// <summary>The files read</summary>
    property Reads: Integer read FReads;
  end;

implementation

uses
  System.SysUtils, System.IOUtils;

{ TD3FakeModelFiles }

constructor TD3FakeModelFiles.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, AnsiString>.Create;
end;

destructor TD3FakeModelFiles.Destroy;
begin
  FFiles.Free;
  inherited Destroy;
end;

procedure TD3FakeModelFiles.AddFromDisk(const AName, AFileName: string);
var
  LBytes: TBytes;
  LData: AnsiString;
begin
  LBytes := TFile.ReadAllBytes(AFileName);
  SetLength(LData, Length(LBytes));
  if Length(LBytes) > 0 then
    Move(LBytes[0], LData[1], Length(LBytes));
  FFiles.AddOrSetValue(LowerCase(AName), LData);
end;

function TD3FakeModelFiles.ReadFile(const AName: AnsiString; out AData: AnsiString; out ATimeStamp: Int64): Boolean;
begin
  Inc(FReads);
  ATimeStamp := 0;
  Result := FFiles.TryGetValue(LowerCase(string(AName)), AData);
end;

end.
