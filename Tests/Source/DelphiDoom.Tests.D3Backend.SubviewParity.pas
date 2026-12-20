{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the subviews, the copies and the  }
{  cinematics against the original                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.SubviewParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the calls that the REAL RB_STD_DrawView, RB_CopyRender, RB_BindVariableStageImage,
// idImage::CopyFramebuffer and idImage::UploadScratch make on the same scenarios: Tools\Verifica\255\
// Build-Harness-Subviews.ps1 compiles them with bcc32c and qgl* stubs that write the lines of TGlCallEncoder. The light
// loop is a stub (PASS RB_ARB2_DrawInteractions); the image a subview leaves in its stage is written again in the
// driver from R_RemoteRender, R_MirrorRender and R_XrayRender; the cinematic is a fake on both sides.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendSubviewParity = class(TObject)
  public
    [Test]
    [TestCase('specchi, xray, telecamere e copie', 'mirrors')]
    [TestCase('cinematiche', 'cinematics')]
    [TestCase('copia di _currentRender', 'postprocess')]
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
  DATA_AREA = 'D3Backend\subviews';

{ TTestD3BackendSubviewParity }

procedure TTestD3BackendSubviewParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LRunner: TTestD3BackendScenario;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TTestD3BackendScenario.Create(LActual, True, True);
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
