{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - mars_city1 against the original   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.MarsCity;

{$I DelphiDoom.D3Backend.inc}

// Only on request, with commercial data that never enter the repository: with DD_D3BACKEND_FOLDER=<folder>,
// TTestD3RenderMarsCityBackend (Tests.D3Render) writes mars_city1.scn there (two views of info_player_start from the
// real frontend), Tools\Verifica\255\Build-Harness-Backend.ps1 -External <folder> writes mars_city1.golden.txt with
// the real C++, and this test runs the same scenario on TD3Backend. Without the variable or the files it passes
// saying so.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  [Category('RealData')]
  TTestD3BackendMarsCity = class(TObject)
  public
    [Test]
    procedure DovrebbeFareLeStesseChiamateDellOriginaleSuMarsCity;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  System.IOUtils,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.D3Backend.BackendScenario;

const
  SFolderVariable = 'DD_D3BACKEND_FOLDER';
  SNoFolder = 'DD_D3BACKEND_FOLDER not set: mars_city1 not compared';
  SNoFiles = 'mars_city1.scn or mars_city1.golden.txt missing in %s: mars_city1 not compared';
  SScenario = 'mars_city1.scn';
  SGolden = 'mars_city1.golden.txt';

{ TTestD3BackendMarsCity }

procedure TTestD3BackendMarsCity.DovrebbeFareLeStesseChiamateDellOriginaleSuMarsCity;
var
  LFolder: string;
  LScenario: TStringList;
  LGolden: TStringList;
  LActual: TStringList;
  LRunner: TTestD3BackendScenario;
begin
  LFolder := GetEnvironmentVariable(SFolderVariable);
  if LFolder = '' then
  begin
    Assert.Pass(SNoFolder);
    Exit;
  end;
  if not TFile.Exists(TPath.Combine(LFolder, SScenario)) or not TFile.Exists(TPath.Combine(LFolder, SGolden)) then
  begin
    Assert.Pass(Format(SNoFiles, [LFolder]));
    Exit;
  end;
  LScenario := TStringList.Create;
  LGolden := TStringList.Create;
  LActual := TStringList.Create;
  LRunner := TTestD3BackendScenario.Create(LActual);
  try
    LScenario.LoadFromFile(TPath.Combine(LFolder, SScenario), TEncoding.ASCII);
    LGolden.LoadFromFile(TPath.Combine(LFolder, SGolden), TEncoding.ASCII);
    LRunner.ExecuteScenario(LScenario);
    System.Writeln(Format('mars_city1 backend: %d lines of the original, %d of TD3Backend', [LGolden.Count,
      LActual.Count]));
    TTestGolden.AssertSameLines(LGolden, LActual);
  finally
    LRunner.Free;
    LActual.Free;
    LGolden.Free;
    LScenario.Free;
  end;
end;

end.
