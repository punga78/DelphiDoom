{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - samples as 44 kHz floats      }
{                                                                              }
{  DecodePCM with UpSamplePCMTo44kHz and GatherChannelSamples on synthetic     }
{  samples; expected values from the text of snd_decoder.cpp,                  }
{  Simd_Generic.cpp and snd_emitter.cpp.                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.Decoder;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Audio.SoundSample.Types, DelphiDoom.Tests.D3Sound.Support,
  DelphiDoom.Tests.D3Sound.MemoryFiles, DelphiDoom.Tests.D3Sound.FakeShaders;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundDecoder = class
  strict private
    FRig: TD3SoundRig;
    FBuffer: TArray<Single>;
    function Sample(const AName: string): TSoundSample;
  public
    /// <summary>A rig with ramps at the three rates</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRipetereQuattroVolteUnCampioneA11025Hz;
    [Test]
    procedure DovrebbeRipetereDueVolteLeCoppieStereoA22050Hz;
    [Test]
    procedure DovrebbeDareZeriOltreLaFine;
    [Test]
    procedure DovrebbeDareZeriPrimaDellInizioEPoiIlLeadin;
    [Test]
    procedure DovrebbeRiprendereIlLoopDopoIlLeadin;
    [Test]
    procedure DovrebbePerdereLaFrazioneDiUnCampioneA11025Hz;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Sound.Types, DelphiDoom.D3Sound.Decoder, DelphiDoom.D3Sound.Channel,
  DelphiDoom.D3Sound.Shader;

{ TTestD3SoundDecoder }

procedure TTestD3SoundDecoder.Setup;
var
  LData: TBytes;
  LIndex: Integer;
begin
  FRig := TD3SoundRig.Create;
  LData := TD3SoundMemoryFiles.MakeWav(11025, 1, 4, 0);
  for LIndex := 0 to 3 do
    PSmallInt(@LData[44 + LIndex * 2])^ := 10 * (LIndex + 1);
  FRig.Files.SetFile('sound/slow.wav', LData);
  LData := TD3SoundMemoryFiles.MakeWav(22050, 2, 2, 0);
  for LIndex := 0 to 3 do
    PSmallInt(@LData[44 + LIndex * 2])^ := 100 + LIndex;
  FRig.Files.SetFile('sound/pairs.wav', LData);
  FRig.Files.SetFile('sound/ramp.wav', TD3SoundMemoryFiles.MakeRampWav(8, 0));
  SetLength(FBuffer, 64);
end;

procedure TTestD3SoundDecoder.TearDown;
begin
  FreeAndNil(FRig);
end;

function TTestD3SoundDecoder.Sample(const AName: string): TSoundSample;
begin
  Result := FRig.Cache.FindSound(AName);
  Assert.IsFalse(Result.IsDefault, AName);
end;

procedure TTestD3SoundDecoder.DovrebbeRipetereQuattroVolteUnCampioneA11025Hz;
begin
  // 44 kHz offset 4 is the second source sample
  TD3SampleDecoder.Decode(Sample('sound/slow.wav'), 4, 8, @FBuffer[0]);
  Assert.AreEqual(Single(20), FBuffer[0]);
  Assert.AreEqual(Single(20), FBuffer[3]);
  Assert.AreEqual(Single(30), FBuffer[4]);
  Assert.AreEqual(Single(30), FBuffer[7]);
end;

procedure TTestD3SoundDecoder.DovrebbeRipetereDueVolteLeCoppieStereoA22050Hz;
begin
  TD3SampleDecoder.Decode(Sample('sound/pairs.wav'), 0, 8, @FBuffer[0]);
  // left, right, the same pair again, then the next pair twice
  Assert.AreEqual(Single(100), FBuffer[0]);
  Assert.AreEqual(Single(101), FBuffer[1]);
  Assert.AreEqual(Single(100), FBuffer[2]);
  Assert.AreEqual(Single(101), FBuffer[3]);
  Assert.AreEqual(Single(102), FBuffer[4]);
  Assert.AreEqual(Single(103), FBuffer[7]);
end;

procedure TTestD3SoundDecoder.DovrebbeDareZeriOltreLaFine;
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FBuffer) do
    FBuffer[LIndex] := -1;
  TD3SampleDecoder.Decode(Sample('sound/ramp.wav'), 6, 10, @FBuffer[0]);
  Assert.AreEqual(Single(6), FBuffer[0]);
  Assert.AreEqual(Single(7), FBuffer[1]);
  Assert.AreEqual(Single(0), FBuffer[2]);
  Assert.AreEqual(Single(0), FBuffer[9]);
  Assert.AreEqual(Single(-1), FBuffer[10], 'non scrive oltre il conteggio');
end;

procedure TTestD3SoundDecoder.DovrebbeDareZeriPrimaDellInizioEPoiIlLeadin;
var
  LChannel: TD3SoundChannel;
begin
  LChannel.Clear;
  LChannel.LeadinSample := Sample('sound/ramp.wav');
  LChannel.GatherChannelSamples(-3, 12, @FBuffer[0]);
  Assert.AreEqual(Single(0), FBuffer[2]);
  Assert.AreEqual(Single(0), FBuffer[3], 'il primo campione vale 0');
  Assert.AreEqual(Single(1), FBuffer[4]);
  Assert.AreEqual(Single(7), FBuffer[10]);
  // no shader: a sound that does not loop
  Assert.AreEqual(Single(0), FBuffer[11]);
end;

procedure TTestD3SoundDecoder.DovrebbeRiprendereIlLoopDopoIlLeadin;
var
  LChannel: TD3SoundChannel;
  LShader: TD3SoundShader;
begin
  LShader := FRig.Shaders.Add('loop', TD3FakeShaderSource.Parms(1, 10, SSF_LOOPING), ['sound/ramp.wav'],
    ['sound/slow.wav']);
  LChannel.Clear;
  LChannel.SoundShader := LShader;
  LChannel.Parms := LShader.Parms;
  // the lead-in is 16 samples at 44 kHz, then the ramp of 8 again and again
  LChannel.LeadinSample := LShader.Leadin(0);
  LChannel.GatherChannelSamples(12, 20, @FBuffer[0]);
  Assert.AreEqual(Single(40), FBuffer[0]);
  Assert.AreEqual(Single(40), FBuffer[3]);
  Assert.AreEqual(Single(0), FBuffer[4]);
  Assert.AreEqual(Single(7), FBuffer[11]);
  Assert.AreEqual(Single(0), FBuffer[12]);
  Assert.AreEqual(Single(7), FBuffer[19]);
end;

procedure TTestD3SoundDecoder.DovrebbePerdereLaFrazioneDiUnCampioneA11025Hz;
begin
  // DecodePCM shifts the count: 2 samples at 44 kHz of an 11025 Hz sample are 0 source samples (the original
  // starts the loops at multiples of 8 for this)
  FillChar(FBuffer[0], 2 * SizeOf(Single), $FF);
  TD3SampleDecoder.Decode(Sample('sound/slow.wav'), 14, 2, @FBuffer[0]);
  Assert.AreEqual(Single(0), FBuffer[0]);
  Assert.AreEqual(Single(0), FBuffer[1]);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundDecoder);

end.
