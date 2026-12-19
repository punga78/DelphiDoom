{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the GL state against the original }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.GlStateParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the calls that the REAL tr_backend.cpp makes on the same scenarios: Tools\Verifica\255\
// Build-Harness-GlState.ps1 compiles RB_SetDefaultGLState, GL_SelectTexture, GL_Cull, GL_TexEnv, GL_ClearStateDelta,
// GL_State and RB_SetGL2D with bcc32c and qgl* stubs that write the lines of TGlCallEncoder.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendGlStateParity = class(TObject)
  public
    [Test]
    [TestCase('reset', 'default')]
    [TestCase('reset con una unita', 'default_one_unit')]
    [TestCase('reset con otto unita', 'default_eight_units')]
    [TestCase('stato prima del reset', 'state_before_default')]
    [TestCase('stato forzato', 'state_forced')]
    [TestCase('fattori di fusione', 'state_blend')]
    [TestCase('errori', 'state_errors')]
    [TestCase('facce e specchi', 'cull_mirror')]
    [TestCase('scelta dell unita', 'select_texture')]
    [TestCase('poche unita di immagine', 'select_texture_few_image_units')]
    [TestCase('ambienti delle texture', 'texenv')]
    [TestCase('vista 2D', 'gl2d')]
    [TestCase('facce invalidate', 'cull_invalidate')]
    [TestCase('sequenza casuale', 'random')]
    procedure DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Backend.GlStateScenario;

const
  DATA_AREA = 'D3Backend\glstate';

{ TTestD3BackendGlStateParity }

procedure TTestD3BackendGlStateParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LRunner: TTestD3GlStateScenario;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TTestD3GlStateScenario.Create(LActual);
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
