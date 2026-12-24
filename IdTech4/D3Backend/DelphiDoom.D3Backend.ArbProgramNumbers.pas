{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the numbers of the programs of the stages      }
{                                                                              }
{  The newShaderStage_t.vertexProgram and fragmentProgram of the stages as     }
{  R_FindARBProgram gives them, on the table of TD3ArbPrograms (slice 9 of     }
{  docs\DOOM3_BACKEND_ARB2.md). Written for the repository.                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.ArbProgramNumbers;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.ArbPrograms.Intf,
  DelphiDoom.D3Backend.ProgramNumbers.Intf;

type
  /// <summary>
  ///   ID3BackendProgramNumbers on ID3ArbPrograms: R_FindARBProgram of GL_VERTEX_PROGRAM_ARB or
  ///   GL_FRAGMENT_PROGRAM_ARB. The original finds them when it parses the material; here when the stage is first
  ///   drawn, so the numbers of the user programs follow the order of the first drawings
  /// </summary>
  TD3ArbProgramNumbers = class(TInterfacedObject, ID3BackendProgramNumbers)
  strict private
    FPrograms: ID3ArbPrograms;
  public
    /// <summary>Over the table of the programs; EArgumentNilException if it is nil</summary>
    constructor Create(const APrograms: ID3ArbPrograms);
    /// <summary>R_FindARBProgram of the program AName (a fragment program if AFragment)</summary>
    function ProgramNumber(const AName: AnsiString; const AFragment: Boolean): Cardinal;
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL;

resourcestring
  SArbProgramNumbersNil = 'The numbers of the programs need the table of the programs';

{ TD3ArbProgramNumbers }

constructor TD3ArbProgramNumbers.Create(const APrograms: ID3ArbPrograms);
begin
  inherited Create;
  if not Assigned(APrograms) then
    raise EArgumentNilException.Create(SArbProgramNumbersNil);
  FPrograms := APrograms;
end;

function TD3ArbProgramNumbers.ProgramNumber(const AName: AnsiString; const AFragment: Boolean): Cardinal;
begin
  if AFragment then
    Result := FPrograms.FindProgram(GL_FRAGMENT_PROGRAM_ARB, AName)
  else
    Result := FPrograms.FindProgram(GL_VERTEX_PROGRAM_ARB, AName);
end;

end.
