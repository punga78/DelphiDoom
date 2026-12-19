{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the frame against the original    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.BackendParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the calls that the REAL tr_backend.cpp, tr_render.cpp, draw_common.cpp and idImage::Bind
// make on the same scenarios: Tools\Verifica\255\Build-Harness-Backend.ps1 compiles them with bcc32c and qgl* stubs
// that write the lines of TGlCallEncoder (with the client arrays and the hashes of the elements of glDrawElements).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendParity = class(TObject)
  public
    [Test]
    [TestCase('comandi del fotogramma', 'commands')]
    [TestCase('profondita opaca', 'depth_opaque')]
    [TestCase('profondita perforata', 'depth_perforated')]
    [TestCase('specchio e sottovista', 'depth_mirror')]
    [TestCase('trucchi della profondita e viste 2D', 'depth_hacks')]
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
  DATA_AREA = 'D3Backend\backend';

{ TTestD3BackendParity }

procedure TTestD3BackendParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LRunner: TTestD3BackendScenario;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TTestD3BackendScenario.Create(LActual);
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
