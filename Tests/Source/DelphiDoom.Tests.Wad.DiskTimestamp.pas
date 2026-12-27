{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Wad library - the time of a file on the disk       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Wad.DiskTimestamp;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  /// <summary>TGameDisk.FileTimestamp is a time_t: UTC, whatever the time zone of the machine (#255)</summary>
  [TestFixture]
  [Category('wad')]
  TTestGameDiskTimestamp = class
  strict private
    FFileName: string;
  public
    /// <summary>A temporary file</summary>
    [Setup]
    procedure Setup;
    /// <summary>Removes the file</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>2026-01-01, 2026-07-01 and the two 02:30 of the night the European daylight saving time ends</summary>
    [Test]
    [TestCase('inverno', '1767225600')]
    [TestCase('estate', '1782864000')]
    [TestCase('prima ora ripetuta', '1792888200')]
    [TestCase('seconda ora ripetuta', '1792891800')]
    procedure DovrebbeDareIlTimestampInUtcSenzaIlFusoDellaMacchina(const ASeconds: string);
  end;

implementation

uses
  Winapi.Windows, System.Classes, System.IOUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Disk;

const
  // 100 ns from 1601-01-01 (FILETIME) to 1970-01-01, and in one second
  UNIX_EPOCH_FILE_TIME = 116444736000000000;
  FILE_TIMES_PER_SECOND = 10000000;

procedure TTestGameDiskTimestamp.Setup;
begin
  FFileName := TPath.GetTempFileName;
end;

procedure TTestGameDiskTimestamp.TearDown;
begin
  TFile.Delete(FFileName);
end;

procedure TTestGameDiskTimestamp.DovrebbeDareIlTimestampInUtcSenzaIlFusoDellaMacchina(const ASeconds: string);
var
  LDisk: IGameDisk;
  LStream: TFileStream;
  LTime: Int64;
begin
  // written as a FILETIME, so no conversion of the time zone is in the expected value
  LTime := UNIX_EPOCH_FILE_TIME + StrToInt64(ASeconds) * FILE_TIMES_PER_SECOND;
  LStream := TFileStream.Create(FFileName, fmOpenReadWrite);
  try
    Assert.IsTrue(SetFileTime(LStream.Handle, nil, nil, @TFileTime(LTime)));
  finally
    LStream.Free;
  end;
  LDisk := TGameDisk.Create;
  Assert.AreEqual(StrToInt64(ASeconds), LDisk.FileTimestamp(FFileName));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestGameDiskTimestamp);

end.
