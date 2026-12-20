{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the ARB programs of the game      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ArbProgramsRealData;

{$I DelphiDoom.D3Backend.inc}

// Commercial data, only on request: Tools\Verifica\255\Build-Harness-Programs.ps1 -External <folder> extracts the
// glprogs of pak000.pk4 into <folder>, runs the REAL draw_arb2.cpp on Tests\Data\D3Backend\programs\real\real.scn and
// writes <folder>\real.golden.txt. With DD_D3PROGRAMS_FOLDER=<folder> this test runs the same scenario on
// TD3ArbPrograms, which reads the programs from the pk4 of Reference\_dati\doom3 through the file system of
// Framework\Formati\Wad (another reader than the extraction of the script), and compares the lines. Without the
// folder or the data the test is skipped.

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendArbProgramsRealData = class(TObject)
  strict private
    class function DataFolder: string; static;
  public
    [Test]
    procedure DovrebbeCaricareIProgrammiDelGiocoComeLOriginale;
  end;

implementation

uses
  System.Classes,
  System.SysUtils,
  System.IOUtils,
  DelphiDoom.Wad.Fs.Types,
  DelphiDoom.Wad.Fs.Intf,
  DelphiDoom.Wad.Fs.Factory,
  DelphiDoom.Tests.Shared.Files,
  DelphiDoom.Tests.Shared.Golden,
  DelphiDoom.Tests.Shared.Skip,
  DelphiDoom.Tests.D3Backend.GameFsProgramSource,
  DelphiDoom.Tests.D3Backend.ProgramsScenario;

const
  SFolderVariable = 'DD_D3PROGRAMS_FOLDER';
  SNoGolden = 'DD_D3PROGRAMS_FOLDER non ha real.golden.txt (Build-Harness-Programs.ps1 -External <cartella>)';
  SNoData = 'mancano i dati di Doom 3 (Reference\_dati\doom3\base\pak000.pk4)';
  SPak = 'base\pak000.pk4';

{ TTestD3BackendArbProgramsRealData }

class function TTestD3BackendArbProgramsRealData.DataFolder: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_DATA');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure TTestD3BackendArbProgramsRealData.DovrebbeCaricareIProgrammiDelGiocoComeLOriginale;
var
  LFolder: string;
  LData: string;
  LSettings: TGameFsSettings;
  LFileSystem: IGameFileSystem;
  LScenario, LGolden, LActual: TStringList;
  LRunner: TTestD3ProgramsScenario;
begin
  LFolder := GetEnvironmentVariable(SFolderVariable);
  if (LFolder = '') or not TFile.Exists(TPath.Combine(LFolder, 'real.golden.txt')) then
    TTestSkip.Ignore(SNoGolden);
  LData := DataFolder;
  if LData = '' then
    TTestSkip.Ignore(SNoData);
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := LData;
  LSettings.SavePath := LData;
  LFileSystem := TGameFileSystemFactory.CreateOnDisk(LSettings);
  LFileSystem.Startup;
  LScenario := TTestFiles.Lines(TTestFiles.DataFile('D3Backend\programs', 'real\real.scn'));
  LGolden := TTestFiles.Lines(TPath.Combine(LFolder, 'real.golden.txt'));
  LActual := TStringList.Create;
  LRunner := TTestD3ProgramsScenario.Create(LActual, '', TTestD3GameFsProgramSource.Create(LFileSystem));
  try
    LRunner.Execute(LScenario);
    TTestGolden.AssertSameLines(LGolden, LActual);
    // the 15 programs of the pack and the 4 missing ones are in the lines: the text that GL receives is the same
    Assert.Contains(LActual.Text, 'PRINTF glprogs/arbVP_glasswarp.txt: File not found');
  finally
    LRunner.Free;
    LActual.Free;
    LGolden.Free;
    LScenario.Free;
    LFileSystem.Shutdown;
  end;
end;

end.
