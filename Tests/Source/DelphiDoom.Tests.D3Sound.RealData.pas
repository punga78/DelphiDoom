{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - samples of the game           }
{                                                                              }
{  Sounds of mars_city1 read from the PK4 of the game (Reference\_dati\doom3   }
{  or DELPHIDOOM_DOOM3_DATA, never in the repository): a WAV and an OGG load,  }
{  and the WAV played at two distances gives the volume of the quadratic       }
{  falloff. Skipped when the data are not on the machine.                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.RealData;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Audio.WaveFile.Intf;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundRealData = class
  strict private
    FFileSystem: IGameFileSystem;
    FFiles: IWaveFileSystem;
    class function DataFolder: string; static;
    function BlockLevel(const AMeters: Single): Double;
  public
    /// <summary>The file system of the game, or a skip</summary>
    [Setup]
    procedure Setup;
    /// <summary>Lets the file system go</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCaricareUnWavDiMarsCity;
    [Test]
    procedure DovrebbeCaricareUnOggDiMarsCity;
    [Test]
    procedure DovrebbeAttenuareUnSuonoDelGiocoConLaDistanza;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Sound.Types,
  DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Factory, DelphiDoom.Audio.D3.Types,
  DelphiDoom.Audio.SoundSample.Types, DelphiDoom.Audio.SoundSample.Cache, DelphiDoom.Audio.WaveFile.GameFileSystem,
  DelphiDoom.Audio.WaveFile.SoundOggDecoder, DelphiDoom.D3Sound.Intf, DelphiDoom.Tests.Shared.Skip,
  DelphiDoom.Tests.D3Sound.Support,
  DelphiDoom.Tests.D3Sound.MemoryFiles, DelphiDoom.Tests.D3Sound.FakeShaders;

const
  SWav = 'sound/cinematics/mars_city1/ship_liftoff.wav';
  SOgg = 'sound/ed/marscity/chair.ogg';
  SNoData = 'the data of Doom 3 are not on this machine (Reference\_dati\doom3\base)';
  DISTANCE_TOLERANCE = 0.02;

class function TTestD3SoundRealData.DataFolder: string;
var
  LCurrent: string;
  LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_DATA');
  if (Result <> '') and TDirectory.Exists(TPath.Combine(Result, 'base')) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\base\pak003.pk4')) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure TTestD3SoundRealData.Setup;
var
  LSettings: TGameFsSettings;
begin
  if DataFolder = '' then
    TTestSkip.Ignore(SNoData);
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := DataFolder;
  LSettings.SavePath := DataFolder;
  FFileSystem := TGameFileSystemFactory.CreateOnDisk(LSettings);
  FFileSystem.Startup;
  FFiles := TWaveGameFileSystem.Create(FFileSystem);
end;

procedure TTestD3SoundRealData.TearDown;
begin
  FFiles := nil;
  if Assigned(FFileSystem) then
    FFileSystem.Shutdown;
  FFileSystem := nil;
end;

procedure TTestD3SoundRealData.DovrebbeCaricareUnWavDiMarsCity;
var
  LCache: TSoundSampleCache;
  LSample: TSoundSample;
begin
  LCache := TSoundSampleCache.Create(FFiles);
  try
    LSample := LCache.FindSound(SWav);
    Assert.IsFalse(LSample.IsDefault, 'non e'' il suono di default');
    Assert.AreEqual(16, Integer(LSample.Format.BitsPerSample));
    Assert.IsTrue(LSample.SizeInSamples > 44100, IntToStr(LSample.SizeInSamples));
  finally
    LCache.Free;
  end;
end;

procedure TTestD3SoundRealData.DovrebbeCaricareUnOggDiMarsCity;
var
  LCache: TSoundSampleCache;
  LSample: TSoundSample;
begin
  LCache := TSoundSampleCache.Create(FFiles, TWaveSoundOggDecoder.Create);
  try
    LSample := LCache.FindSound(SOgg);
    Assert.IsFalse(LSample.IsDefault, 'decodificato');
    Assert.IsFalse(LSample.IsOgg, 'i campioni sono decodificati alla lettura');
    Assert.IsTrue(LSample.SizeInSamples > 0);
  finally
    LCache.Free;
  end;
end;

function TTestD3SoundRealData.BlockLevel(const AMeters: Single): Double;
var
  LRig: TD3SoundRig;
  LEmitter: ID3SoundEmitter;
  LIndex: Integer;
begin
  LRig := TD3SoundRig.Create(FFiles);
  try
    LRig.Shaders.Add('liftoff', TD3FakeShaderSource.Parms(1, 11, SSF_OMNIDIRECTIONAL), [SWav]);
    LEmitter := LRig.World.AllocSoundEmitter;
    LEmitter.UpdateEmitter(TIdVec3.Create(AMeters / D3_DOOM_TO_METERS, 0, 0), 100, Default(TSoundShaderParms));
    Assert.IsTrue(LEmitter.StartSound('liftoff', 1, 0, 0) > 0);
    LRig.MixNextBlock;
    // the first block of the sample, the same at every distance: its level says the volume
    Result := 0;
    for LIndex := 0 to High(LRig.Output.Last) do
      Result := Result + Abs(LRig.Output.Last[LIndex]);
    LEmitter := nil;
  finally
    LRig.Free;
  end;
end;

procedure TTestD3SoundRealData.DovrebbeAttenuareUnSuonoDelGiocoConLaDistanza;
var
  LNear: Double;
  LFar: Double;
  LFraction: Double;
begin
  LNear := BlockLevel(0.5);
  Assert.IsTrue(LNear > 0, 'il primo blocco non e'' silenzio');
  LFar := BlockLevel(6);
  // ( 1 - ( 6 - 1 ) / ( 11 - 1 ) )^2: a quarter of the level within the minimum distance
  LFraction := 1 - (6 - 1) / (11 - 1);
  Assert.AreEqual(LFraction * LFraction, LFar / LNear, LFraction * LFraction * DISTANCE_TOLERANCE);
  Assert.AreEqual(Double(0), BlockLevel(12), 'oltre la distanza massima');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundRealData);

end.
