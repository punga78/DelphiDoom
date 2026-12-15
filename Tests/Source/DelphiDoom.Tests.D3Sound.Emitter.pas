{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - the emitter                   }
{                                                                              }
{  The rules of idSoundEmitterLocal (snd_emitter.cpp) on synthetic samples:    }
{  length, choice of the sample, NO_DUPS, PLAY_ONCE, channels, stop, fade,     }
{  free and the end of a sound. Expected values worked out by hand on the      }
{  C++ text; no C++ parity (snd_emitter.cpp does not build without OpenAL).    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.Emitter;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Sound.Intf, DelphiDoom.Tests.D3Sound.Support,
  DelphiDoom.Tests.D3Sound.MemoryFiles, DelphiDoom.Tests.D3Sound.FakeShaders;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundEmitter = class
  strict private
    FRig: TD3SoundRig;
    FEmitter: ID3SoundEmitter;
    function ChannelSample(const AIndex: Integer): string;
    function ChannelOn(const AIndex: Integer): Boolean;
  public
    /// <summary>A rig with four samples and some shaders, and one emitter at the origin</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRestituireLaDurataInMillisecondi;
    [Test]
    procedure DovrebbeDimezzareLaDurataDiUnCampioneStereo;
    [Test]
    procedure DovrebbeScegliereIlCampioneConLaDiversita;
    [Test]
    procedure DovrebbePrendereIlCampioneSeguenteConNoDups;
    [Test]
    procedure DovrebbePreferireIlLeadinAllaVoce;
    [Test]
    procedure NonDovrebbeRiavviareUnoShaderPlayOnce;
    [Test]
    procedure NonDovrebbeAvviareDueVolteLoStessoShaderNelloStessoBlocco;
    [Test]
    procedure DovrebbeSostituireIlSuonoDelloStessoCanale;
    [Test]
    procedure DovrebbeAvereAlMassimoOttoCanali;
    [Test]
    procedure DovrebbeFermareUnCanaleESvuotarlo;
    [Test]
    procedure DovrebbeFinireUnSuonoSenzaLoopDopoLaSuaDurata;
    [Test]
    procedure NonDovrebbeFinireUnSuonoInLoop;
    [Test]
    procedure DovrebbeDissolvereDalBloccoSeguente;
    [Test]
    procedure DovrebbeLiberareDopoLaFineDeiSuoni;
    [Test]
    procedure DovrebbeLiberareSubitoERiusareLoSlot;
    [Test]
    procedure DovrebbeSovrascrivereIParametriDiversiDaZero;
    [Test]
    procedure NonDovrebbeFareNullaSenzaMondo;
    [Test]
    procedure NonDovrebbeAvviareUnoShaderSconosciuto;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Sound.Types, DelphiDoom.D3Sound.Types,
  DelphiDoom.D3Sound.Emitter, DelphiDoom.D3Sound.Fade;

const
  // the time of the mixing is 0: a sound starts at the next block
  FIRST_BLOCK = 4096;

procedure TTestD3SoundEmitter.Setup;
begin
  FRig := TD3SoundRig.Create;
  // one second at 22050 Hz: 44100 samples at 44 kHz
  FRig.Files.SetFile('sound/one.wav', TD3SoundMemoryFiles.MakeWav(22050, 1, 22050, 1000));
  FRig.Files.SetFile('sound/two.wav', TD3SoundMemoryFiles.MakeWav(44100, 1, 4410, 1000));
  FRig.Files.SetFile('sound/three.wav', TD3SoundMemoryFiles.MakeWav(11025, 1, 1000, 1000));
  FRig.Files.SetFile('sound/stereo.wav', TD3SoundMemoryFiles.MakeWav(44100, 2, 44100, 1000));
  FRig.Shaders.Add('one', TD3FakeShaderSource.Parms(1, 10), ['sound/one.wav']);
  FRig.Shaders.Add('loop', TD3FakeShaderSource.Parms(1, 10, SSF_LOOPING), ['sound/two.wav']);
  FRig.Shaders.Add('stereo', TD3FakeShaderSource.Parms(1, 10), ['sound/stereo.wav']);
  FRig.Shaders.Add('three', TD3FakeShaderSource.Parms(1, 10), ['sound/one.wav', 'sound/two.wav',
    'sound/three.wav']);
  FRig.Shaders.Add('nodups', TD3FakeShaderSource.Parms(1, 10, SSF_NO_DUPS), ['sound/one.wav', 'sound/two.wav']);
  FRig.Shaders.Add('once', TD3FakeShaderSource.Parms(1, 10, SSF_PLAY_ONCE), ['sound/one.wav']);
  FRig.Shaders.Add('leadin', TD3FakeShaderSource.Parms(1, 10, SSF_LOOPING), ['sound/two.wav'], ['sound/three.wav']);
  FEmitter := FRig.World.AllocSoundEmitter;
  FEmitter.UpdateEmitter(TIdVec3.Create(0, 0, 0), 100, Default(TSoundShaderParms));
end;

procedure TTestD3SoundEmitter.TearDown;
begin
  FEmitter := nil;
  FreeAndNil(FRig);
end;

function TTestD3SoundEmitter.ChannelSample(const AIndex: Integer): string;
var
  LEmitter: TD3SoundEmitterLocal;
begin
  LEmitter := FRig.World.Emitter(FEmitter.Index);
  if Assigned(LEmitter.Channels[AIndex].LeadinSample) then
    Result := LEmitter.Channels[AIndex].LeadinSample.Name
  else
    Result := '';
end;

function TTestD3SoundEmitter.ChannelOn(const AIndex: Integer): Boolean;
begin
  Result := FRig.World.Emitter(FEmitter.Index).Channels[AIndex].TriggerState;
end;

procedure TTestD3SoundEmitter.DovrebbeRestituireLaDurataInMillisecondi;
begin
  Assert.AreEqual(1000, FEmitter.StartSound('one', D3_SCHANNEL_ANY, 0, 0));
  Assert.AreEqual(FIRST_BLOCK, FRig.World.Emitter(FEmitter.Index).Channels[0].Trigger44kHzTime);
  Assert.IsTrue(FEmitter.CurrentlyPlaying);
end;

procedure TTestD3SoundEmitter.DovrebbeDimezzareLaDurataDiUnCampioneStereo;
begin
  // 44100 frames of two values: 88200 samples, halved
  Assert.AreEqual(1000, FEmitter.StartSound('stereo', D3_SCHANNEL_ANY, 0, 0));
end;

procedure TTestD3SoundEmitter.DovrebbeScegliereIlCampioneConLaDiversita;
begin
  // ( int )( 0.5 * 3 ) = 1; a diversity of 1 is out of the list and gives 0
  // the same shader starts once a block
  FEmitter.StartSound('three', 1, 0.5, 0);
  Assert.AreEqual('sound/two.wav', ChannelSample(0));
  FRig.MixNextBlock;
  FEmitter.StartSound('three', 2, 1.0, 0);
  Assert.AreEqual('sound/one.wav', ChannelSample(1));
  FRig.MixNextBlock;
  FEmitter.StartSound('three', 3, 0.99, 0);
  Assert.AreEqual('sound/three.wav', ChannelSample(2));
end;

procedure TTestD3SoundEmitter.DovrebbePrendereIlCampioneSeguenteConNoDups;
begin
  FEmitter.StartSound('nodups', 1, 0, 0);
  Assert.AreEqual('sound/one.wav', ChannelSample(0));
  // the last sample of any channel, on or off, is not played again
  FEmitter.StopSound(1);
  FEmitter.StartSound('one', 1, 0, 0);
  FRig.MixNextBlock;
  FEmitter.StartSound('nodups', 2, 0, 0);
  Assert.AreEqual('sound/two.wav', ChannelSample(1));
end;

procedure TTestD3SoundEmitter.DovrebbePreferireIlLeadinAllaVoce;
begin
  // the lead-in of 1000 frames at 11025 Hz: 4000 samples, 90 ms
  Assert.AreEqual(90, FEmitter.StartSound('leadin', D3_SCHANNEL_ANY, 0, 0));
  Assert.AreEqual('sound/three.wav', ChannelSample(0));
end;

procedure TTestD3SoundEmitter.NonDovrebbeRiavviareUnoShaderPlayOnce;
begin
  Assert.AreEqual(1000, FEmitter.StartSound('once', 1, 0, 0));
  FRig.MixNextBlock;
  Assert.AreEqual(0, FEmitter.StartSound('once', 2, 0, 0));
  Assert.IsFalse(ChannelOn(1));
end;

procedure TTestD3SoundEmitter.NonDovrebbeAvviareDueVolteLoStessoShaderNelloStessoBlocco;
begin
  Assert.AreEqual(1000, FEmitter.StartSound('one', 1, 0, 0));
  Assert.AreEqual(0, FEmitter.StartSound('one', 2, 0, 0));
  FRig.MixNextBlock;
  Assert.AreEqual(1000, FEmitter.StartSound('one', 2, 0, 0));
end;

procedure TTestD3SoundEmitter.DovrebbeSostituireIlSuonoDelloStessoCanale;
begin
  FEmitter.StartSound('one', 1, 0, 0);
  FEmitter.StartSound('loop', 2, 0, 0);
  FEmitter.StartSound('three', 1, 0.5, 0);
  // the sound of channel 1 stops and the new one takes the first free place, its own
  Assert.IsTrue(ChannelOn(0));
  Assert.AreEqual('sound/two.wav', ChannelSample(0));
  Assert.AreEqual(2, FRig.World.GetStatistics.PlayingChannels);
end;

procedure TTestD3SoundEmitter.DovrebbeAvereAlMassimoOttoCanali;
var
  LIndex: Integer;
begin
  // the same shader cannot start twice in a block: one block each
  for LIndex := 1 to D3_SOUND_MAX_CHANNELS do
  begin
    Assert.AreEqual(1000, FEmitter.StartSound('three', LIndex, 0, 0), IntToStr(LIndex));
    FRig.MixNextBlock;
  end;
  Assert.AreEqual(0, FEmitter.StartSound('one', D3_SOUND_MAX_CHANNELS + 1, 0, 0));
  Assert.AreEqual(D3_SOUND_MAX_CHANNELS, FRig.World.GetStatistics.PlayingChannels);
end;

procedure TTestD3SoundEmitter.DovrebbeFermareUnCanaleESvuotarlo;
begin
  FEmitter.StartSound('one', 1, 0, 0);
  FEmitter.StartSound('loop', 2, 0, 0);
  FEmitter.StopSound(1);
  Assert.IsFalse(ChannelOn(0));
  Assert.AreEqual('', ChannelSample(0));
  Assert.IsTrue(ChannelOn(1));
  FEmitter.StopSound(D3_SCHANNEL_ANY);
  Assert.IsFalse(ChannelOn(1));
end;

procedure TTestD3SoundEmitter.DovrebbeFinireUnSuonoSenzaLoopDopoLaSuaDurata;
var
  LBlock: Integer;
begin
  FEmitter.StartSound('one', 1, 0, 0);
  // the sound ends when trigger + 44100 < the time of the mixing: 4096 + 44100 = 48196, the block of 49152
  for LBlock := 1 to 11 do
    FRig.MixNextBlock;
  Assert.AreEqual(45056, FRig.System.GetCurrent44kHzTime);
  FRig.PlaceListener(TIdVec3.Create(0, 0, 0));
  Assert.IsTrue(FEmitter.CurrentlyPlaying, 'ancora in suono a 45056');
  FRig.MixNextBlock;
  FRig.PlaceListener(TIdVec3.Create(0, 0, 0));
  Assert.IsFalse(FEmitter.CurrentlyPlaying, 'finito a 49152');
  Assert.AreEqual(0, FRig.World.GetStatistics.PlayingChannels);
end;

procedure TTestD3SoundEmitter.NonDovrebbeFinireUnSuonoInLoop;
var
  LBlock: Integer;
begin
  FEmitter.StartSound('loop', 1, 0, 0);
  for LBlock := 1 to 20 do
    FRig.MixNextBlock;
  FRig.PlaceListener(TIdVec3.Create(0, 0, 0));
  Assert.IsTrue(FEmitter.CurrentlyPlaying);
end;

procedure TTestD3SoundEmitter.DovrebbeDissolvereDalBloccoSeguente;
var
  LFade: TD3SoundFade;
begin
  FEmitter.StartSound('loop', 1, 0, 0);
  FEmitter.FadeSound(1, -20, 0.5);
  LFade := FRig.World.Emitter(FEmitter.Index).Channels[0].ChannelFade;
  Assert.AreEqual(FIRST_BLOCK, LFade.FadeStart44kHz);
  // MillisecondsToSamples( 500 ) = 500 * 44
  Assert.AreEqual(FIRST_BLOCK + 22000, LFade.FadeEnd44kHz);
  Assert.AreEqual(Single(-20), LFade.FadeEndVolume);
  Assert.AreEqual(Single(-10), LFade.FadeDbAt44kHz(FIRST_BLOCK + 11000));
end;

procedure TTestD3SoundEmitter.DovrebbeLiberareDopoLaFineDeiSuoni;
var
  LLocal: TD3SoundEmitterLocal;
  LBlock: Integer;
begin
  FEmitter.StartSound('one', 1, 0, 0);
  LLocal := FRig.World.Emitter(FEmitter.Index);
  FEmitter.FreeEmitter(False);
  Assert.AreEqual(D3_REMOVE_STATUS_WAITSAMPLEFINISHED, LLocal.RemoveStatus);
  Assert.AreEqual(1, FRig.World.GetStatistics.Emitters, 'ancora del mondo mentre suona');
  for LBlock := 1 to 12 do
    FRig.MixNextBlock;
  FRig.PlaceListener(TIdVec3.Create(0, 0, 0));
  Assert.AreEqual(D3_REMOVE_STATUS_SAMPLEFINISHED, LLocal.RemoveStatus);
  Assert.AreEqual(0, FRig.World.GetStatistics.Emitters);
end;

procedure TTestD3SoundEmitter.DovrebbeLiberareSubitoERiusareLoSlot;
var
  LIndex: Integer;
  LOther: ID3SoundEmitter;
begin
  LIndex := FEmitter.Index;
  Assert.AreEqual(1, LIndex, 'lo slot 0 non si da''');
  FEmitter.StartSound('loop', 1, 0, 0);
  FEmitter.FreeEmitter(True);
  Assert.IsFalse(FEmitter.CurrentlyPlaying);
  LOther := FRig.World.AllocSoundEmitter;
  Assert.AreEqual(LIndex, LOther.Index);
  Assert.AreEqual(2, FRig.World.AllocSoundEmitter.Index);
end;

procedure TTestD3SoundEmitter.DovrebbeSovrascrivereIParametriDiversiDaZero;
var
  LBase: TSoundShaderParms;
  LOver: TSoundShaderParms;
  LResult: TSoundShaderParms;
begin
  LBase := TD3FakeShaderSource.Parms(1, 10, SSF_LOOPING, -3);
  LBase.SoundClass := 2;
  LOver := TD3FakeShaderSource.Parms(0, 20, SSF_GLOBAL, 0);
  LResult := TD3SoundEmitterLocal.OverrideParms(LBase, LOver);
  Assert.AreEqual(Single(1), LResult.MinDistance);
  Assert.AreEqual(Single(20), LResult.MaxDistance);
  Assert.AreEqual(Single(-3), LResult.Volume);
  Assert.AreEqual(2, LResult.SoundClass);
  Assert.AreEqual(SSF_LOOPING or SSF_GLOBAL, LResult.SoundShaderFlags);
end;

procedure TTestD3SoundEmitter.NonDovrebbeFareNullaSenzaMondo;
var
  LEmitter: ID3SoundEmitter;
begin
  LEmitter := FEmitter;
  FEmitter := nil;
  FreeAndNil(FRig);
  // the entity keeps the emitter after the world is gone
  Assert.AreEqual(0, LEmitter.StartSound('one', 1, 0, 0));
  LEmitter.StopSound(D3_SCHANNEL_ANY);
  LEmitter.FadeSound(D3_SCHANNEL_ANY, -10, 1);
  LEmitter.FreeEmitter(False);
  Assert.IsFalse(LEmitter.CurrentlyPlaying);
end;

procedure TTestD3SoundEmitter.NonDovrebbeAvviareUnoShaderSconosciuto;
begin
  Assert.AreEqual(0, FEmitter.StartSound('missing', 1, 0, 0));
  Assert.IsFalse(FEmitter.CurrentlyPlaying);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundEmitter);

end.
