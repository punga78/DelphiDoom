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
  DelphiDoom.D3Backend.ProgramNumbers.Intf;

type
  /// <summary>
  ///   ID3BackendProgramNumbers for the tests: the name of a program is its number (the scenarios give the numbers that
  ///   the original keeps in newShaderStage_t)
  /// </summary>
  TTestD3BackendProgramNumbers = class(TInterfacedObject, ID3BackendProgramNumbers)
  public
    /// <summary>The number written in AName</summary>
    function ProgramNumber(const AName: AnsiString; const AFragment: Boolean): Cardinal;
  end;

implementation

uses
  System.SysUtils;

{ TTestD3BackendProgramNumbers }

function TTestD3BackendProgramNumbers.ProgramNumber(const AName: AnsiString; const AFragment: Boolean): Cardinal;
begin
  Result := Cardinal(StrToInt(string(AName)));
end;

end.
