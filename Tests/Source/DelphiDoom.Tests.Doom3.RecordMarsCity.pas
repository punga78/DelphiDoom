{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - Doom3 -record on mars_city1       }
{                                                                              }
{  The real data (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, read only    }
{  if they are there): ten frames of the view of the player and the eight      }
{  views of the render summary through the whole ARB2 backend on the           }
{  recording device, twice. Every image of the views must load, no frame may   }
{  fail, and the two runs must give the same calls, drawings and stable sums.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.RecordMarsCity;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('doom3')]
  [Category('RealData')]
  TTestDoom3RecordMarsCity = class(TObject)
  strict private
    class function Base: string; static;
    class function Run(const ABase, AFolder, AFile: string; const ALines: TStrings): Integer; static;
    class function Value(const ALines: TStrings; const APrefix: string): string; static;
  public
    /// <summary>Doom3 -record -frames 110 -from 101 on mars_city1, twice</summary>
    [Test]
    procedure DovrebbeRegistrareIFotogrammiSenzaErroriEUgualiDueVolte;
  end;

implementation

uses
  System.SysUtils,
  System.IOUtils,
  DelphiDoom.Clock.ManualClock,
  DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.RecordApplication;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/mars_city1';

{ TTestDoom3RecordMarsCity }

class function TTestDoom3RecordMarsCity.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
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

class function TTestDoom3RecordMarsCity.Run(const ABase, AFolder, AFile: string; const ALines: TStrings): Integer;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
begin
  LOutput := TStringBuilder.Create;
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
        LOutput.Append(AText);
      end;
    LEnvironment.BasePath := ABase;
    LEnvironment.SavePath := AFolder;
    Result := TD3RecordApplication.Run(['-record', TPath.Combine(AFolder, AFile), '-frames', '110', '-from', '101',
      '+set', 'fs_basepath', ABase, '+set', 'fs_savepath', AFolder, '+map', SMap], LEnvironment);
    ALines.Text := LOutput.ToString;
  finally
    LOutput.Free;
  end;
end;

class function TTestDoom3RecordMarsCity.Value(const ALines: TStrings; const APrefix: string): string;
var
  LLine: string;
begin
  for LLine in ALines do
    if LLine.StartsWith(APrefix) then
      Exit(LLine);
  Result := '';
end;

procedure TTestDoom3RecordMarsCity.DovrebbeRegistrareIFotogrammiSenzaErroriEUgualiDueVolte;
var
  LBase, LFolder: string;
  LFirst, LSecond: TStringList;

  // the line without the sums of the whole lines (the texcoord read beyond a block: README of IdTech4\Doom3)
  function Stable(const ALine: string): string;
  var
    LAt, LEnd: Integer;
  begin
    Result := ALine;
    LAt := Result.IndexOf(', sum ');
    if LAt >= 0 then
    begin
      LEnd := Result.IndexOf(',', LAt + 2);
      Result := Result.Remove(LAt, LEnd - LAt);
    end;
    LAt := Result.IndexOf('sum of the sums ');
    if LAt >= 0 then
    begin
      LEnd := Result.IndexOf(',', LAt);
      Result := Result.Remove(LAt, LEnd - LAt + 2);
    end;
  end;

  // only the lines of the summary of the backend, without the name of the file
  procedure BackendLines(const ALines: TStringList);
  var
    LLine: Integer;
  begin
    for LLine := ALines.Count - 1 downto 0 do
      if not ALines[LLine].StartsWith('backend ') or ALines[LLine].StartsWith('backend file:') then
        ALines.Delete(LLine);
  end;

var
  LIndex: Integer;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LFolder := TPath.Combine(TPath.GetTempPath, 'dd255record' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LFolder);
  LFirst := TStringList.Create;
  LSecond := TStringList.Create;
  try
    Assert.AreEqual(D3_EXIT_OK, Run(LBase, LFolder, 'first.txt', LFirst), LFirst.Text);
    Assert.AreEqual(D3_EXIT_OK, Run(LBase, LFolder, 'second.txt', LSecond), LSecond.Text);
    System.Writeln(Value(LFirst, 'backend frames:'));
    System.Writeln(Value(LFirst, 'backend summary views:'));
    System.Writeln(Value(LFirst, 'backend images:'));
    Assert.AreEqual('backend failures: 0', Value(LFirst, 'backend failures:'));
    Assert.IsTrue(Value(LFirst, 'backend images:').EndsWith(', 0 not loaded)'), Value(LFirst, 'backend images:'));
    Assert.IsTrue(Value(LFirst, 'backend programs:').EndsWith('ARB2 path 1'), Value(LFirst, 'backend programs:'));
    Assert.IsTrue(TFile.Exists(TPath.Combine(LFolder, 'first.txt')));
    // the same frames twice: calls, drawings, stable sums and names of every frame
    // (the lines of the engine before the summary differ: the second run finds the config of the first)
    BackendLines(LFirst);
    BackendLines(LSecond);
    Assert.AreEqual(LFirst.Count, LSecond.Count);
    for LIndex := 0 to LFirst.Count - 1 do
      Assert.AreEqual(Stable(LFirst[LIndex]), Stable(LSecond[LIndex]));
  finally
    LSecond.Free;
    LFirst.Free;
    if TDirectory.Exists(LFolder) then
      TDirectory.Delete(LFolder, True);
  end;
end;

end.
