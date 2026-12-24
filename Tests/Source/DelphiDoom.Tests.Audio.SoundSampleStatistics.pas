{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the audio library - the totals of the sound cache      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Audio.SoundSampleStatistics;

{$I DelphiDoom.Audio.inc}

interface

uses
  System.SysUtils, System.Classes, DUnitX.TestFramework, DelphiDoom.Audio.WaveFile.Intf, DelphiDoom.Audio.SoundSample.Cache,
  DelphiDoom.Tests.Audio.WaveFile;

type
  [TestFixture]
  [Category('audio')]
  TTestAudioSoundSampleStatistics = class
  strict private
    FFiles: TFakeWaveFileSystem;
    FFilesRef: IWaveFileSystem;
    FCache: TSoundSampleCache;
    class function Wave(const AChannels, ARate, ABytes: Integer): TBytes; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareZeroSenzaCache;
    [Test]
    procedure DovrebbeSommareComeListSounds;
    [Test]
    procedure DovrebbeDareICampioniNellOrdineDellaRichiesta;
  end;

implementation

uses
  DelphiDoom.Audio.SoundSample.Statistics;

{ TTestAudioSoundSampleStatistics }

class function TTestAudioSoundSampleStatistics.Wave(const AChannels, ARate, ABytes: Integer): TBytes;
var
  LStream: TBytesStream;

  procedure PutText(const AText: AnsiString);
  begin
    LStream.WriteBuffer(AText[1], Length(AText));
  end;

  procedure PutValue(const AValue: Cardinal; const ASize: Integer);
  begin
    LStream.WriteBuffer(AValue, ASize);
  end;

begin
  LStream := TBytesStream.Create;
  try
    PutText('RIFF');
    PutValue(Cardinal(36 + ABytes), 4);
    PutText('WAVEfmt ');
    PutValue(16, 4);
    PutValue(1, 2);
    PutValue(Cardinal(AChannels), 2);
    PutValue(Cardinal(ARate), 4);
    PutValue(Cardinal(ARate * AChannels * 2), 4);
    PutValue(Cardinal(AChannels * 2), 2);
    PutValue(16, 2);
    PutText('data');
    PutValue(Cardinal(ABytes), 4);
    Result := Copy(LStream.Bytes, 0, LStream.Size);
  finally
    LStream.Free;
  end;
  SetLength(Result, Length(Result) + ABytes);
end;

procedure TTestAudioSoundSampleStatistics.Setup;
begin
  FFiles := TFakeWaveFileSystem.Create;
  FFilesRef := FFiles;
  FCache := TSoundSampleCache.Create(FFilesRef);
end;

procedure TTestAudioSoundSampleStatistics.TearDown;
begin
  FCache.Free;
  FFilesRef := nil;
end;

procedure TTestAudioSoundSampleStatistics.DovrebbeDareZeroSenzaCache;
var
  LStatistics: TSoundSampleStatistics;
begin
  LStatistics := TSoundSampleStatistics.Collect(nil);
  Assert.AreEqual(0, LStatistics.Sounds);
  Assert.AreEqual(Int64(0), LStatistics.ListedMilliseconds);
end;

procedure TTestAudioSoundSampleStatistics.DovrebbeSommareComeListSounds;
var
  LStatistics: TSoundSampleStatistics;
begin
  // a second at 44100 Hz mono, a second at 22050 Hz stereo (the same bytes), a sound that is not there
  FFiles.Add('mono.wav', Wave(1, 44100, 88200));
  FFiles.Add('stereo.wav', Wave(2, 22050, 88200));
  FCache.FindSound('mono.wav');
  FCache.FindSound('stereo.wav');
  FCache.FindSound('missing.wav');
  LStatistics := TSoundSampleStatistics.Collect(FCache);
  Assert.AreEqual(3, LStatistics.Sounds);
  Assert.AreEqual(2, LStatistics.Loaded);
  Assert.AreEqual(1, LStatistics.Defaulted);
  Assert.AreEqual(1, LStatistics.Stereo);
  // objectSize: 44100 + 44100 + the 8192 of the default sound
  Assert.AreEqual(Int64(96392), LStatistics.TotalSamples);
  Assert.AreEqual(Int64(88200 + 88200 + 16384), LStatistics.MemoryBytes);
  // LengthIn44kHzSamples / 44: 44100 / 44 + 88200 / 44 + 8192 / 44 (the stereo second counts twice)
  Assert.AreEqual(Int64(1002 + 2004 + 186), LStatistics.ListedMilliseconds);
  Assert.AreEqual(Int64(2000), LStatistics.LoadedMilliseconds);
end;

procedure TTestAudioSoundSampleStatistics.DovrebbeDareICampioniNellOrdineDellaRichiesta;
begin
  FFiles.Add('b.wav', Wave(1, 11025, 10));
  FCache.FindSound('B.WAV');
  FCache.FindSound('a.wav');
  Assert.AreEqual('b.wav', FCache.Samples[0].Name);
  Assert.AreEqual('a.wav', FCache.Samples[1].Name);
  Assert.IsTrue(FCache.Samples[1].IsDefault);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestAudioSoundSampleStatistics);

end.
