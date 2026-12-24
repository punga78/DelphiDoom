{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the mega textures against the     }
{  original                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.MegaTextureParity;

{$I DelphiDoom.D3Backend.inc}

// The golden files are the lines of the REAL MegaTexture.cpp on the same scenarios: Tools\Verifica\255\
// Build-Harness-MegaTexture.ps1 compiles idMegaTexture and idTextureLevel with bcc32c and the real idlib (idMath::Sqrt,
// idVec3, idFile_Permanent), stubs of GL and of the images that write the lines of the Delphi fakes, and the synthetic
// .mega files of the scenarios. The floating point exceptions are masked as in the renderer (TD3FloatMask).

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendMegaTextureParity = class(TObject)
  public
    [Test]
    [TestCase('intestazioni e nomi dei file', 'header')]
    [TestCase('un livello solo', 'single')]
    [TestCase('lati dispari', 'odd')]
    [TestCase('cvar', 'cvars')]
    [TestCase('otto livelli e file corto', 'deep')]
    [TestCase('mappatura della superficie', 'mapping')]
    procedure DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.D3Backend.FloatMask,
  DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Backend.FakeLog,
  DelphiDoom.Tests.D3Backend.MegaTextureScenario;

const
  DATA_AREA = 'D3Backend\megatexture';

{ TTestD3BackendMegaTextureParity }

procedure TTestD3BackendMegaTextureParity.DovrebbeFareLeStesseChiamateDellOriginale(const AName: string);
var
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LRunner: TTestD3MegaTextureScenario;
  LMask: TD3FloatMask;
begin
  LScenario := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'scenarios\' + AName + '.scn'));
  LGolden := TTestFiles.Lines(TTestFiles.DataFile(DATA_AREA, 'golden\' + AName + '.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TTestD3MegaTextureScenario.Create(LActual, TTestD3BackendLog.Create);
  LMask := TD3FloatMask.Create;
  try
    LRunner.Run(LScenario);
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LMask.Free;
    LRunner.Free;
    LActual.Free;
    LGolden.Free;
    LScenario.Free;
  end;
end;

end.
