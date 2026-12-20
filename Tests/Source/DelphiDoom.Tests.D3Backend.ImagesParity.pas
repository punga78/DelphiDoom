{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the uploads of the images         }
{  against the original                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ImagesParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the calls of the REAL Image_load.cpp, Image_init.cpp and Image_process.cpp on the same
// scenarios: Tools\Verifica\255\Build-Harness-Images.ps1 compiles GenerateImage, GenerateCubeImage, PurgeImage, Bind,
// the generator functions of the built in images and R_MipMap with bcc32c and qgl* stubs that write the lines of
// TGlCallEncoder (the pixels of every mip level as an FNV-1a hash).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendImagesParity = class(TObject)
  public
    [Test]
    [TestCase('immagini del motore', 'builtin')]
    [TestCase('formati e riduzioni', 'generate')]
    [TestCase('cubi', 'cube')]
    [TestCase('unita ed errori', 'bind')]
    [TestCase('copie del framebuffer e fotogrammi delle cinematiche', 'copy')]
    procedure DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Backend.ImagesScenario;

const
  DATA_AREA = 'D3Backend\images';

{ TTestD3BackendImagesParity }

procedure TTestD3BackendImagesParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LRunner: TTestD3ImagesScenario;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TTestD3ImagesScenario.Create(LActual);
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
