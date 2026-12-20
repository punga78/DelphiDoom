{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the shader passes and the fog     }
{  against the original                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ShaderPassParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the calls that the REAL RB_STD_DrawView makes with its shader passes, texgens, fog and blend
// lights and light scale (draw_common.cpp, tr_render.cpp, tr_backend.cpp, R_SkyboxTexGen of tr_light.cpp) on the same
// scenarios: Tools\Verifica\255\Build-Harness-ShaderPasses.ps1 compiles them with bcc32c and qgl* stubs that write the
// lines of TGlCallEncoder. Only the light loop is a stub (PASS RB_ARB2_DrawInteractions).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendShaderPassParity = class(TObject)
  public
    [Test]
    [TestCase('stadi a funzione fissa', 'stages')]
    [TestCase('texgen di cielo, schermo, vetro e riflesso', 'texgens')]
    [TestCase('stadi con i programmi', 'newstages')]
    [TestCase('post process e seconda chiamata', 'postprocess')]
    [TestCase('nebbia e luci di fusione', 'fog')]
    [TestCase('scala della luce', 'lightscale')]
    procedure DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Backend.BackendScenario;

const
  DATA_AREA = 'D3Backend\shaderpasses';

{ TTestD3BackendShaderPassParity }

procedure TTestD3BackendShaderPassParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LRunner: TTestD3BackendScenario;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TTestD3BackendScenario.Create(LActual, True);
  try
    LRunner.ExecuteScenario(LScenario);
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LRunner.Free;
    LActual.Free;
    LGolden.Free;
    LScenario.Free;
  end;
end;

end.
