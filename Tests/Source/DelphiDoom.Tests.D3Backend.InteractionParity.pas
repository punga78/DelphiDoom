{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the interactions against the      }
{  original                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.InteractionParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the calls that the REAL RB_ARB2_DrawInteractions, RB_ARB2_CreateDrawInteractions,
// RB_ARB2_DrawInteraction, RB_CreateSingleDrawInteractions, RB_SubmittInteraction, R_SetDrawInteraction,
// RB_BakeTextureMatrixIntoTexgen, RB_DetermineLightScale and the stencil shadows make on the same scenarios:
// Tools\Verifica\255\Build-Harness-Interactions.ps1 compiles them with bcc32c and qgl* stubs that write the lines of
// TGlCallEncoder (with the hashes of the program parameters and of the vertexes of every glDrawElements).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendInteractionParity = class(TObject)
  public
    [Test]
    [TestCase('una luce e una luce ambiente', 'basic')]
    [TestCase('stadi delle superfici e delle luci', 'stages')]
    [TestCase('liste, ombre, spazi e trucchi della profondita', 'lists')]
    [TestCase('cvar delle interazioni e superficie senza cache', 'cvars')]
    [TestCase('quattro unita fisse', 'units4')]
    procedure DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Backend.InteractionScenario;

const
  DATA_AREA = 'D3Backend\interactions';

function RunScenario(const AName: string): TStringList;
var
  LScenario: TStringList;
  LRunner: TTestD3BackendInteractionScenario;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn'));
  Result := TStringList.Create;
  LRunner := TTestD3BackendInteractionScenario.Create(Result);
  try
    LRunner.ExecuteScenario(LScenario);
  finally
    LRunner.Free;
    LScenario.Free;
  end;
end;

{ TTestD3BackendInteractionParity }

procedure TTestD3BackendInteractionParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LGolden: TStringList;
  LActual: TStringList;
begin
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := RunScenario(AName);
  try
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LActual.Free;
    LGolden.Free;
  end;
end;

end.
