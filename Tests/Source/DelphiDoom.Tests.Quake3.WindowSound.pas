{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the sound effects of           }
{  "-glwindow", with a screen and a PCM output that are fakes (no window and   }
{  no audio)                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.WindowSound;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.GameHost.Audio.Intf,
  DelphiDoom.Quake3.DedicatedServer, DelphiDoom.Quake3.Screen.Intf, DelphiDoom.Tests.Quake3.ScreenFake,
  DelphiDoom.Tests.Q3Render.GlApiFake, DelphiDoom.Tests.Q3Render.GlContextFake,
  DelphiDoom.Tests.Quake3.PcmOutputFake;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3WindowSound = class
  strict private
    FFolder: string;
    FLog: TStringBuilder;
    FServer: TQ3DedicatedServer;
    FScreenKeeper: IQ3Screen;
    FOutput: TQ3FakePcmOutput;
    FOutputKeeper: IGameHostPcmOutput;
    procedure CreateServer(const AArguments: array of string; const ASound: IGameHostPcmOutput);
    procedure WriteWave(const AName: string; AValue: SmallInt; ACount: Integer);
    function PlayedPeak: Integer;
    function OutputPeak: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure ConLaFinestraDovrebbeAprireLUscita;
    [Test]
    procedure SenzaFinestraNonDovrebbeAprireLUscita;
    [Test]
    procedure ConSInitSoundAZeroNonDovrebbeAprireLUscita;
    [Test]
    procedure SenzaSchedaAudioDovrebbeProseguireSenzaSuono;
    [Test]
    procedure UnSuonoDiCgameDovrebbeArrivareAllUscita;
    [Test]
    procedure ConSVolumeAZeroDovrebbeEssereSilenzio;
    [Test]
    procedure IlPrimoSuonoRegistratoNonDovrebbeAvereLHandleZero;
    [Test]
    procedure LaDistruzioneDelServerDovrebbeChiudereLUscita;
    [Test]
    procedure LeVariabiliDelSuonoNonDovrebberoFarScrivereQ3Config;
    [Test]
    procedure LaMusicaDiCgameDovrebbeArrivareAllUscitaEFermarsi;
    [Test]
    procedure IlComandoMusicDovrebbeAvviareLaMusica;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock,
  DelphiDoom.Quake3.Clock.Adapter, DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine,
  DelphiDoom.Quake3.Factory;

const
  SOUND_NAME = 'sound/test.wav';

procedure TTestQ3WindowSound.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'ddq3snd_' + TGUID.NewGuid.ToString.Substring(1, 8));
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa\sound'));
  FLog := TStringBuilder.Create;
  FServer := nil;
  FScreenKeeper := TQ3FakeScreen.Create(TQ3FakeGlContext.Create(TQ3FakeGlApi.Create));
  FOutput := TQ3FakePcmOutput.Create;
  FOutputKeeper := FOutput;
end;

procedure TTestQ3WindowSound.TearDown;
begin
  FServer.Free;
  FScreenKeeper := nil;
  FOutputKeeper := nil;
  FLog.Free;
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

procedure TTestQ3WindowSound.CreateServer(const AArguments: array of string; const ASound: IGameHostPcmOutput);
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LArguments: TArray<string>;
  LIndex: Integer;
begin
  LArguments := TArray<string>.Create('-fs_basepath', FFolder, '-fs_homepath', TPath.Combine(FFolder, 'home'));
  for LIndex := 0 to High(AArguments) do
    LArguments := LArguments + [AArguments[LIndex]];
  Assert.IsTrue(TQ3CommandLine.Parse(LArguments, LOptions, LError), LError);
  LClock := TManualClock.Create;
  FServer := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      FLog.Append(AText);
    end,
    function(const AEvents: IGameHostEventSink): IQ3Screen
    begin
      Result := FScreenKeeper;
    end, nil, ASound);
end;

// a mono WAV of 16 bit at 22050 Hz with ACount samples of AValue
procedure TTestQ3WindowSound.WriteWave(const AName: string; AValue: SmallInt; ACount: Integer);
var
  LStream: TMemoryStream;
  LIndex: Integer;

  procedure Tag(const AText: AnsiString);
  begin
    LStream.WriteBuffer(AText[1], Length(AText));
  end;

  procedure Long(AData: Integer);
  begin
    LStream.WriteBuffer(AData, SizeOf(AData));
  end;

  procedure Short(AData: SmallInt);
  begin
    LStream.WriteBuffer(AData, SizeOf(AData));
  end;

begin
  LStream := TMemoryStream.Create;
  try
    Tag('RIFF');
    Long(36 + ACount * 2);
    Tag('WAVE');
    Tag('fmt ');
    Long(16);
    Short(1);
    Short(1);
    Long(22050);
    Long(44100);
    Short(2);
    Short(16);
    Tag('data');
    Long(ACount * 2);
    for LIndex := 1 to ACount do
      Short(AValue);
    LStream.SaveToFile(TPath.Combine(FFolder, 'baseoa\' + AName.Replace('/', '\')));
  finally
    LStream.Free;
  end;
end;

// registers the sound as cgame does, starts it, mixes a frame and gives the loudest sample the output gets
function TTestQ3WindowSound.PlayedPeak: Integer;
begin
  WriteWave(SOUND_NAME, 10000, 4000);
  CreateServer(['-cgame', '-glwindow', '+set', 's_volume', '0.8'], FOutput);
  FServer.Parts.Sound.Host.StartLocalSound(FServer.Parts.Sound.Host.RegisterSound(SOUND_NAME, False), 1);
  FServer.Parts.Sound.Update;
  Result := OutputPeak;
end;

function TTestQ3WindowSound.OutputPeak: Integer;
var
  LSample: SmallInt;
begin
  Result := 0;
  for LSample in FOutput.Pull(8192) do
    if Abs(LSample) > Result then
      Result := Abs(LSample);
end;

procedure TTestQ3WindowSound.ConLaFinestraDovrebbeAprireLUscita;
begin
  CreateServer(['-cgame', '-glwindow'], FOutput);
  Assert.AreEqual<Integer>(1, FOutput.Opens);
  Assert.IsTrue(Assigned(FServer.Parts.Sound));
  Assert.IsTrue(FLog.ToString.Contains('sound effects at 22050 Hz'), FLog.ToString);
end;

procedure TTestQ3WindowSound.SenzaFinestraNonDovrebbeAprireLUscita;
begin
  CreateServer(['-cgame'], FOutput);
  Assert.AreEqual<Integer>(0, FOutput.Opens);
  Assert.IsFalse(Assigned(FServer.Parts.Sound));
end;

procedure TTestQ3WindowSound.ConSInitSoundAZeroNonDovrebbeAprireLUscita;
begin
  CreateServer(['-cgame', '-glwindow', '+set', 's_initsound', '0'], FOutput);
  Assert.AreEqual<Integer>(0, FOutput.Opens);
  Assert.IsFalse(Assigned(FServer.Parts.Sound));
  Assert.IsTrue(FLog.ToString.Contains('not initializing'), FLog.ToString);
end;

procedure TTestQ3WindowSound.SenzaSchedaAudioDovrebbeProseguireSenzaSuono;
var
  LOutput: IGameHostPcmOutput;
begin
  LOutput := TQ3FakePcmOutput.Create(False);
  CreateServer(['-cgame', '-glwindow'], LOutput);
  Assert.IsFalse(Assigned(FServer.Parts.Sound));
  Assert.IsTrue(FLog.ToString.Contains('no sound device'), FLog.ToString);
end;

procedure TTestQ3WindowSound.UnSuonoDiCgameDovrebbeArrivareAllUscita;
begin
  // 10000 * 127 (channel) * 204 (s_volume 0.8 * 255) >> 8 >> 8
  Assert.AreEqual<Integer>(3953, PlayedPeak);
end;

procedure TTestQ3WindowSound.ConSVolumeAZeroDovrebbeEssereSilenzio;
var
  LSample: SmallInt;
begin
  WriteWave(SOUND_NAME, 10000, 4000);
  CreateServer(['-cgame', '-glwindow', '+set', 's_volume', '0'], FOutput);
  FServer.Parts.Sound.Host.StartLocalSound(FServer.Parts.Sound.Host.RegisterSound(SOUND_NAME, False), 1);
  FServer.Parts.Sound.Update;
  for LSample in FOutput.Pull(8192) do
    Assert.AreEqual<Integer>(0, LSample);
end;

procedure TTestQ3WindowSound.IlPrimoSuonoRegistratoNonDovrebbeAvereLHandleZero;
begin
  // sound/feedback/hit.wav (not there) keeps the handle 0, as in S_BeginRegistration
  WriteWave(SOUND_NAME, 1, 16);
  CreateServer(['-cgame', '-glwindow'], FOutput);
  Assert.AreEqual<Integer>(1, FServer.Parts.Sound.Host.RegisterSound(SOUND_NAME, False));
end;

procedure TTestQ3WindowSound.LaDistruzioneDelServerDovrebbeChiudereLUscita;
begin
  CreateServer(['-cgame', '-glwindow'], FOutput);
  Assert.IsTrue(FOutput.IsOpen);
  FreeAndNil(FServer);
  Assert.IsFalse(FOutput.IsOpen);
end;

procedure TTestQ3WindowSound.LeVariabiliDelSuonoNonDovrebberoFarScrivereQ3Config;
begin
  CreateServer(['-cgame', '-glwindow', '-frames', '2'], FOutput);
  FServer.Run;
  Assert.IsFalse(TFile.Exists(TPath.Combine(FFolder, 'home\baseoa\q3config.cfg')));
end;

procedure TTestQ3WindowSound.LaMusicaDiCgameDovrebbeArrivareAllUscitaEFermarsi;
begin
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa\music'));
  WriteWave('music/test.wav', 10000, 40000);
  CreateServer(['-cgame', '-glwindow', '+set', 's_musicvolume', '0.25'], FOutput);
  FServer.Parts.Sound.Host.StartBackgroundTrack('music/test', '');
  FServer.Parts.Sound.Update;
  // 10000 * 64 (s_musicvolume 0.25, smoothed to 0.25) >> 8; a mono file on both sides
  Assert.AreEqual<Integer>(2500, OutputPeak);
  FServer.Parts.Sound.Host.StopBackgroundTrack;
  // what was mixed before the stop is still in the buffer of the device: it is read away first
  FServer.Parts.Sound.Update;
  OutputPeak;
  FServer.Parts.Sound.Update;
  Assert.AreEqual<Integer>(0, OutputPeak);
end;

procedure TTestQ3WindowSound.IlComandoMusicDovrebbeAvviareLaMusica;
begin
  TDirectory.CreateDirectory(TPath.Combine(FFolder, 'baseoa\music'));
  WriteWave('music/test.wav', 10000, 40000);
  CreateServer(['-cgame', '-glwindow', '+set', 's_musicvolume', '0.25'], FOutput);
  FServer.Parts.ClientConsole.Commands.ExecuteString('music music/test');
  FServer.Parts.Sound.Update;
  Assert.AreEqual<Integer>(2500, OutputPeak);
  FServer.Parts.ClientConsole.Commands.ExecuteString('music');
  Assert.IsTrue(FLog.ToString.Contains('music <musicfile> [loopfile]'), FLog.ToString);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3WindowSound);

end.
