{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the ARB programs against the      }
{  original                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ProgramsParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the calls and the console of the REAL draw_arb2.cpp on the same scenarios:
// Tools\Verifica\255\Build-Harness-Programs.ps1 compiles progs[], R_LoadARBProgram, R_FindARBProgram,
// R_ReloadARBPrograms_f and R_ARB2_Init with bcc32c, qgl* stubs that write the lines of TGlCallEncoder and a file
// system on Tests\Data\D3Backend\programs.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendProgramsParity = class(TObject)
  public
    [Test]
    [TestCase('programmi dell originale', 'builtin')]
    [TestCase('errori del driver', 'errors')]
    [TestCase('programmi dei materiali', 'find')]
    [TestCase('contesto ed estensioni', 'config')]
    procedure DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Backend.ProgramsScenario;

const
  DATA_AREA = 'D3Backend\programs';

{ TTestD3BackendProgramsParity }

procedure TTestD3BackendProgramsParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LScenarioFile: string;
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LRunner: TTestD3ProgramsScenario;
begin
  LScenarioFile := TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn');
  LScenario := TTestFiles.Lines(LScenarioFile);
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TTestD3ProgramsScenario.Create(LActual, ExtractFileDir(LScenarioFile));
  try
    LRunner.Execute(LScenario);
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LRunner.Free;
    LActual.Free;
    LGolden.Free;
    LScenario.Free;
  end;
end;

end.
