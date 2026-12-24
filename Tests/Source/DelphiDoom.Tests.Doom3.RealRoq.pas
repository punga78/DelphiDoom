{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - the cinematics of the packs       }
{                                                                              }
{  The real data (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, read only    }
{  if they are there): a RoQ of pak000.pk4 opened as the renderer of the       }
{  program opens the videoMap of a stage, and its frames asked at some times.  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.RealRoq;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('doom3')]
  [Category('RealData')]
  TTestDoom3RealRoq = class(TObject)
  strict private
    class function Base: string; static;
  public
    /// <summary>video/data.roq of pak000.pk4 through TD3RenderBackend.OpenRoq, and a file that is not there</summary>
    [Test]
    procedure DovrebbeDareIFotogrammiDiUnaCinematicaDelPacchetto;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  DelphiDoom.Clock.ManualClock,
  DelphiDoom.Wad.Fs.Disk,
  DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.Cinematic.Types,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.Doom3.Types,
  DelphiDoom.Doom3.Engine,
  DelphiDoom.Doom3.RenderBackend,
  DelphiDoom.Tests.D3Backend.LineLog;

const
  SPak = 'base\pak000.pk4';
  SVideo = 'video/data.roq';
  // the times of the frames asked (milliseconds of the clock of the caller)
  TIMES: array[0..3] of Integer = (0, 40, 500, 2000);

{ TTestDoom3RealRoq }

class function TTestDoom3RealRoq.Base: string;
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

procedure TTestDoom3RealRoq.DovrebbeDareIFotogrammiDiUnaCinematicaDelPacchetto;
var
  LBase, LSave: string;
  LEnvironment: TD3EngineEnvironment;
  LEngine: TD3Engine;
  LLines: TStringList;
  LLog: ILog;
  LCinematic: ID3BackendCinematic;
  LFrame: TD3BackendCinematicFrame;
  LTime, LFrames: Integer;
begin
  LBase := Base;
  if LBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  LSave := TPath.Combine(TPath.GetTempPath, 'dd255roq' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(LSave);
  LLines := TStringList.Create;
  LEngine := nil;
  try
    LEnvironment := Default(TD3EngineEnvironment);
    LEnvironment.Clock := TManualClock.Create;
    LEnvironment.Disk := TGameDisk.Create;
    LEnvironment.DiskWriter := TGameDiskWriter.Create;
    LEnvironment.Output :=
      procedure(const AText: string)
      begin
      end;
    LEnvironment.BasePath := LBase;
    LEnvironment.SavePath := LSave;
    LEngine := TD3Engine.Create(LEnvironment);
    LEngine.Init(['+set', 'fs_basepath', AnsiString(LBase), '+set', 'fs_savepath', AnsiString(LSave)]);
    LLog := TTestD3BackendLineLog.Create(LLines);
    LCinematic := TD3RenderBackend.OpenRoq(LEngine.Files, LLog, SVideo, True, False);
    LFrames := 0;
    for LTime in TIMES do
    begin
      LFrame := LCinematic.ImageForTime(LTime);
      if not Assigned(LFrame.Pixels) then
        Continue;
      Inc(LFrames);
      Assert.IsTrue((LFrame.Width > 0) and (LFrame.Height > 0), Format('size at %d ms', [LTime]));
      Assert.AreEqual(LFrame.Width * LFrame.Height * 4, Integer(Length(LFrame.Pixels)));
    end;
    System.Writeln(Format('%s: %d frames of %d asked, %d x %d', [SVideo, LFrames, Length(TIMES), LFrame.Width,
      LFrame.Height]));
    Assert.IsTrue(LFrames > 0, 'frames of the cinematic: ' + LLines.Text);
    Assert.AreEqual(0, LLines.Count, LLines.Text);
    // a file that is not there: a warning and no image (the stage binds _black)
    LCinematic := TD3RenderBackend.OpenRoq(LEngine.Files, LLog, 'video/none.roq', True, False);
    Assert.IsNull(LCinematic.ImageForTime(0).Pixels);
    Assert.AreEqual(1, LLines.Count, LLines.Text);
  finally
    LCinematic := nil;
    LLog := nil;
    LEngine.Free;
    LLines.Free;
    if TDirectory.Exists(LSave) then
      TDirectory.Delete(LSave, True);
  end;
end;

end.
