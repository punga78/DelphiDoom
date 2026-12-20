{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the numbers of the programs       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeProgramNumbers;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Generics.Collections,
  DelphiDoom.D3Backend.ProgramNumbers.Intf;

type
  /// <summary>
  ///   ID3BackendProgramNumbers for the tests: a name that is a number is that number (the scenarios give the numbers
  ///   that the original keeps in newShaderStage_t); any other name gets the next number from 100, the same every time
  ///   (the programs of a material of the declarations)
  /// </summary>
  TTestD3BackendProgramNumbers = class(TInterfacedObject, ID3BackendProgramNumbers)
  strict private
    FNumbers: TDictionary<AnsiString, Cardinal>;
  public
    /// <summary>No name has a number yet</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>The number written in AName, or the one given to the name</summary>
    function ProgramNumber(const AName: AnsiString; const AFragment: Boolean): Cardinal;
  end;

implementation

uses
  System.SysUtils;

const
  FIRST_NAMED_PROGRAM = 100;

{ TTestD3BackendProgramNumbers }

constructor TTestD3BackendProgramNumbers.Create;
begin
  inherited Create;
  FNumbers := TDictionary<AnsiString, Cardinal>.Create;
end;

destructor TTestD3BackendProgramNumbers.Destroy;
begin
  FNumbers.Free;
  inherited Destroy;
end;

function TTestD3BackendProgramNumbers.ProgramNumber(const AName: AnsiString; const AFragment: Boolean): Cardinal;
var
  LNumber: Integer;
begin
  if TryStrToInt(string(AName), LNumber) then
    Exit(Cardinal(LNumber));
  if not FNumbers.TryGetValue(AName, Result) then
  begin
    Result := FIRST_NAMED_PROGRAM + Cardinal(FNumbers.Count);
    FNumbers.Add(AName, Result);
  end;
end;

end.
