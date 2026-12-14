{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the background track of the Quake III sound system     }
{                                                                              }
{  Files in memory, a DMA device that plays nothing: no audio is opened.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Audio.Q3.BackgroundTrack;
{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DUnitX.TestFramework, DelphiDoom.Audio.Q3.Intf,
  DelphiDoom.Audio.Q3.SoundSystem, DelphiDoom.Tests.Audio.Q3.Fakes;

type
  [TestFixture]
  [Category('Audio.Q3')]
  TTestQ3BackgroundTrack = class
  strict private
    FClockIntf: IQ3SoundClock;
    FDevice: TQ3FakeDevice;
    FDeviceIntf: IQ3SoundDevice;
    FFiles: TQ3FakeFileSource;
    FFilesIntf: IQ3SoundFileSource;
    FSystem: TQ3SoundSystem;
    FTrack: IQ3BackgroundMusic;
    FWarnings: TList<string>;
    // a stereo 16 bit WAV of AFrames frames: the left channel is AValue, the right one its opposite
    procedure AddWave(const AName: string; ARate, AFrames: Integer; AValue: SmallInt);
    function Buffered: Integer;
    function Left(AIndex: Integer): Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRiempireSoloLoSpazioLiberoDelFlusso;
    [Test]
    procedure DovrebbeScalareICampioniColVolumeAmmorbiditoDellaC;
    [Test]
    procedure ConLaMusicaAZeroDovrebbeSfumareFinoAlSilenzio;
    [Test]
    procedure DovrebbeSuonareLIntroEPoiRipetereIlCiclo;
    [Test]
    procedure UnCicloDelloStessoFileNonDovrebbeRileggerlo;
    [Test]
    procedure SenzaCicloDovrebbeFinireColFile;
    [Test]
    procedure FermareDovrebbeSvuotareIlFlusso;
    [Test]
    procedure FermareSenzaMusicaNonDovrebbeSvuotareIlFlusso;
    [Test]
    procedure FermareTuttiISuoniDovrebbeFermareLaMusica;
    [Test]
    procedure DaMutoNonDovrebbeAlimentareIlFlusso;
    [Test]
    procedure UnFileCheMancaDovrebbeSoloAvvisare;
    [Test]
    procedure UnFileCheNonEUnSuonoDovrebbeSoloAvvisare;
    [Test]
    procedure UnIntroVuotoDovrebbeLasciareLaMusicaInCorso;
    [Test]
    [TestCase('senza estensione', 'music/a,music/a.wav')]
    [TestCase('wav cercato come ogg', 'music/b.wav,music/b.ogg')]
    [TestCase('ogg cercato come wav', 'music/a.ogg,music/a.wav')]
    procedure DovrebbeCercareIlFileConLeEstensioni(const ARequested, AStored: string);
    [Test]
    procedure UnFileNonA22kStereoDovrebbeAvvisare;
    [Test]
    procedure ConUnaFrequenzaBassaNonDovrebbeBloccarsi;
    [Test]
    procedure DovrebbeLeggereGliOttoBitMono;
    [Test]
    procedure DovrebbeSuonareUnOgg;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Audio.Q3.Types, DelphiDoom.Audio.Q3.Factory, DelphiDoom.Audio.Q3.BackgroundTrack,
  DelphiDoom.Sndfile.Intf, DelphiDoom.Sound.Factory;

procedure TTestQ3BackgroundTrack.Setup;
var
  LSndfile: ISndfile;
begin
  FClockIntf := TQ3FakeClock.Create;
  FDevice := TQ3FakeDevice.Create;
  FDeviceIntf := FDevice;
  FDevice.Configure(2, 8192, 16, 22050, 1);
  FFiles := TQ3FakeFileSource.Create;
  FFilesIntf := FFiles;
  FWarnings := TList<string>.Create;
  LSndfile := TSoundFactory.CreateEngine;
  FSystem := TQ3SoundSystemFactory.CreateSoundSystem(FDeviceIntf, FClockIntf, LSndfile, FFilesIntf);
  FTrack := TQ3BackgroundTrack.Create(FSystem.State, FSystem.Raw, LSndfile, FFilesIntf,
    procedure(AText: string)
    begin
      FWarnings.Add(AText);
    end);
  FSystem.UseBackgroundMusic(FTrack);
  FSystem.Init;
  FSystem.BeginRegistration;
end;

procedure TTestQ3BackgroundTrack.TearDown;
begin
  FTrack := nil;
  FSystem.Free;
  FWarnings.Free;
  FFilesIntf := nil;
  FDeviceIntf := nil;
  FClockIntf := nil;
end;

procedure TTestQ3BackgroundTrack.AddWave(const AName: string; ARate, AFrames: Integer; AValue: SmallInt);
var
  LSamples: TArray<SmallInt>;
  LPayload: TBytes;
  LIndex: Integer;
begin
  SetLength(LSamples, AFrames * 2);
  for LIndex := 0 to AFrames - 1 do
  begin
    LSamples[LIndex * 2] := AValue;
    LSamples[LIndex * 2 + 1] := -AValue;
  end;
  SetLength(LPayload, Length(LSamples) * SizeOf(SmallInt));
  Move(LSamples[0], LPayload[0], Length(LPayload));
  FFiles.Files.AddOrSetValue(AName, TQ3TestWav.Build(2, ARate, 16, LPayload));
end;

function TTestQ3BackgroundTrack.Buffered: Integer;
begin
  Result := FSystem.State.RawEnd - FSystem.State.SoundTime;
end;

function TTestQ3BackgroundTrack.Left(AIndex: Integer): Integer;
begin
  Result := FSystem.State.RawSamples[AIndex].Left;
end;

procedure TTestQ3BackgroundTrack.DovrebbeRiempireSoloLoSpazioLiberoDelFlusso;
begin
  AddWave('music/long.wav', 22050, 40000, 1000);
  FTrack.Start('music/long.wav', '');
  FTrack.Update;
  Assert.AreEqual<Integer>(Q3_MAX_RAW_SAMPLES, Buffered);
  // nothing has been played: there is no room
  FTrack.Update;
  Assert.AreEqual<Integer>(Q3_MAX_RAW_SAMPLES, Buffered);
  // 1000 pairs played: 1000 pairs added
  Inc(FSystem.State.SoundTime, 1000);
  FTrack.Update;
  Assert.AreEqual<Integer>(Q3_MAX_RAW_SAMPLES, Buffered);
  Assert.AreEqual<Integer>(Q3_MAX_RAW_SAMPLES + 1000, FSystem.State.RawEnd);
end;

procedure TTestQ3BackgroundTrack.DovrebbeScalareICampioniColVolumeAmmorbiditoDellaC;
begin
  AddWave('music/long.wav', 22050, 40000, 1000);
  FSystem.State.MusicVolume := 0.25;
  FTrack.Start('music/long.wav', '');
  FTrack.Update;
  // (0.5 + 0.25 * 2) / 4 = 0.25, intVolume 64
  Assert.AreEqual<Integer>(64000, Left(0));
  Assert.AreEqual<Integer>(-64000, FSystem.State.RawSamples[0].Right);
  Inc(FSystem.State.SoundTime, 100);
  FTrack.Update;
  // (0.25 + 0.5) / 4 = 0.1875, intVolume 48 (the ring wraps at its start)
  Assert.AreEqual<Integer>(48000, Left(0));
end;

procedure TTestQ3BackgroundTrack.ConLaMusicaAZeroDovrebbeSfumareFinoAlSilenzio;
var
  LStep: Integer;
begin
  AddWave('music/long.wav', 22050, 200000, 1000);
  FSystem.State.MusicVolume := 0;
  FTrack.Start('music/long.wav', '');
  FTrack.Update;
  // the quirk of the C: the first frames are still heard, at 0.125
  Assert.AreEqual<Integer>(32000, Left(0));
  for LStep := 1 to 5 do
  begin
    Inc(FSystem.State.SoundTime, Q3_MAX_RAW_SAMPLES);
    FTrack.Update;
  end;
  Assert.AreEqual<Integer>(0, Left(0));
end;

procedure TTestQ3BackgroundTrack.DovrebbeSuonareLIntroEPoiRipetereIlCiclo;
begin
  AddWave('music/intro.wav', 22050, 10, 1000);
  AddWave('music/loop.wav', 22050, 20, 2000);
  FSystem.State.MusicVolume := 0.25;
  FTrack.Start('music/intro', 'music/loop');
  FTrack.Update;
  Assert.AreEqual<Integer>(64000, Left(9));
  Assert.AreEqual<Integer>(128000, Left(10));
  Assert.AreEqual<Integer>(128000, Left(30));
  Assert.IsTrue(FTrack.IsPlaying);
  Assert.AreEqual<Integer>(Q3_MAX_RAW_SAMPLES, Buffered);
end;

procedure TTestQ3BackgroundTrack.UnCicloDelloStessoFileNonDovrebbeRileggerlo;
begin
  AddWave('music/short.wav', 22050, 100, 1000);
  FTrack.Start('music/short.wav', '');
  FTrack.Update;
  Assert.IsTrue(FTrack.IsPlaying);
  Assert.AreEqual<Integer>(Q3_MAX_RAW_SAMPLES, Buffered);
  Assert.AreEqual<Integer>(1, FFiles.Reads);
end;

procedure TTestQ3BackgroundTrack.SenzaCicloDovrebbeFinireColFile;
begin
  AddWave('music/short.wav', 22050, 100, 1000);
  FTrack.Start('music/short.wav', '');
  FTrack.ClearLoop;
  FTrack.Update;
  Assert.IsFalse(FTrack.IsPlaying);
  // what was given to the mixer is still to be heard
  Assert.AreEqual<Integer>(100, FSystem.State.RawEnd);
end;

procedure TTestQ3BackgroundTrack.FermareDovrebbeSvuotareIlFlusso;
begin
  AddWave('music/long.wav', 22050, 40000, 1000);
  FSystem.StartBackgroundTrack('music/long.wav', '');
  FSystem.Update;
  Assert.IsTrue(FSystem.State.RawEnd > 0);
  FSystem.StopBackgroundTrack;
  Assert.IsFalse(FTrack.IsPlaying);
  Assert.AreEqual<Integer>(0, FSystem.State.RawEnd);
  FSystem.Update;
  Assert.AreEqual<Integer>(0, FSystem.State.RawEnd);
end;

procedure TTestQ3BackgroundTrack.FermareSenzaMusicaNonDovrebbeSvuotareIlFlusso;
begin
  FSystem.State.RawEnd := 123;
  FTrack.Stop;
  Assert.AreEqual<Integer>(123, FSystem.State.RawEnd);
end;

procedure TTestQ3BackgroundTrack.FermareTuttiISuoniDovrebbeFermareLaMusica;
begin
  AddWave('music/long.wav', 22050, 40000, 1000);
  FTrack.Start('music/long.wav', '');
  FSystem.DisableSounds;
  Assert.IsFalse(FTrack.IsPlaying);
end;

procedure TTestQ3BackgroundTrack.DaMutoNonDovrebbeAlimentareIlFlusso;
begin
  AddWave('music/long.wav', 22050, 40000, 1000);
  FTrack.Start('music/long.wav', '');
  FSystem.State.SoundMuted := True;
  FTrack.Update;
  Assert.AreEqual<Integer>(0, FSystem.State.RawEnd);
end;

procedure TTestQ3BackgroundTrack.UnFileCheMancaDovrebbeSoloAvvisare;
begin
  AddWave('music/long.wav', 22050, 40000, 1000);
  FTrack.Start('music/long.wav', '');
  // the track of before is closed even if the new one is not there
  FTrack.Start('music/none', '');
  FTrack.Update;
  Assert.IsFalse(FTrack.IsPlaying);
  Assert.AreEqual<Integer>(0, FSystem.State.RawEnd);
  Assert.AreEqual<Integer>(1, FWarnings.Count);
  Assert.IsTrue(FWarnings[0].Contains('couldn''t open music file music/none.wav'), FWarnings[0]);
end;

procedure TTestQ3BackgroundTrack.UnFileCheNonEUnSuonoDovrebbeSoloAvvisare;
begin
  FFiles.Files.Add('music/bad.wav', TBytes.Create(1, 2, 3, 4));
  FTrack.Start('music/bad.wav', '');
  Assert.IsFalse(FTrack.IsPlaying);
  Assert.AreEqual<Integer>(1, FWarnings.Count);
end;

procedure TTestQ3BackgroundTrack.UnIntroVuotoDovrebbeLasciareLaMusicaInCorso;
begin
  AddWave('music/long.wav', 22050, 40000, 1000);
  FTrack.Start('music/long.wav', '');
  FTrack.Start('', '');
  Assert.IsTrue(FTrack.IsPlaying);
  Assert.AreEqual<Integer>(0, FWarnings.Count);
end;

procedure TTestQ3BackgroundTrack.DovrebbeCercareIlFileConLeEstensioni(const ARequested, AStored: string);
begin
  // the sound engine reads the content, not the name
  AddWave(AStored, 22050, 100, 1000);
  FTrack.Start(ARequested, '');
  Assert.IsTrue(FTrack.IsPlaying);
  Assert.AreEqual<Integer>(0, FWarnings.Count);
end;

procedure TTestQ3BackgroundTrack.UnFileNonA22kStereoDovrebbeAvvisare;
begin
  AddWave('music/fast.wav', 44100, 100, 1000);
  FTrack.Start('music/fast.wav', '');
  Assert.IsTrue(FTrack.IsPlaying);
  Assert.AreEqual<Integer>(1, FWarnings.Count);
  Assert.IsTrue(FWarnings[0].Contains('is not 22k stereo'), FWarnings[0]);
end;

procedure TTestQ3BackgroundTrack.ConUnaFrequenzaBassaNonDovrebbeBloccarsi;
begin
  AddWave('music/slow.wav', 11025, 40000, 1000);
  FTrack.Start('music/slow.wav', '');
  FTrack.Update;
  Assert.AreEqual<Integer>(Q3_MAX_RAW_SAMPLES, Buffered);
  // room for one pair only: less than a frame of the file
  Inc(FSystem.State.SoundTime, 1);
  FTrack.Update;
  Assert.AreEqual<Integer>(Q3_MAX_RAW_SAMPLES - 1, Buffered);
end;

procedure TTestQ3BackgroundTrack.DovrebbeLeggereGliOttoBitMono;
begin
  FFiles.Files.Add('music/mono.wav', TQ3TestWav.Build(1, 22050, 8, TBytes.Create(192, 64)));
  FSystem.State.MusicVolume := 0.25;
  FTrack.Start('music/mono.wav', '');
  FTrack.ClearLoop;
  FTrack.Update;
  // (192 - 128) shl 8 * 64
  Assert.AreEqual<Integer>(1048576, Left(0));
  Assert.AreEqual<Integer>(1048576, FSystem.State.RawSamples[0].Right);
  Assert.AreEqual<Integer>(-1048576, Left(1));
end;

procedure TTestQ3BackgroundTrack.DovrebbeSuonareUnOgg;
begin
  FFiles.Files.Add('music/track.ogg', TFile.ReadAllBytes(TQ3TestData.Path('..\..\Pk3\src\sounds\zpkogg.ogg')));
  // the name of the map has no extension, as "music/sonic5"
  FTrack.Start('music/track.ogg', '');
  Assert.IsTrue(FTrack.IsPlaying);
  FTrack.Update;
  Assert.IsTrue(FSystem.State.RawEnd > 0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3BackgroundTrack);

end.
