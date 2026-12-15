{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 sound world - the world and the mixing      }
{                                                                              }
{  A sample of a known value played from known places: the block that the      }
{  device receives says the volume (distance, private sounds, the listener of  }
{  the sound itself, stereo, loops). Expected values worked out by hand on     }
{  snd_world.cpp; the distance is LengthFast (an approximation, as the C++),   }
{  hence a tolerance of 2% where a distance is between the two ranges.         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Sound.World;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Sound.Intf, DelphiDoom.Tests.D3Sound.Support,
  DelphiDoom.Tests.D3Sound.MemoryFiles, DelphiDoom.Tests.D3Sound.FakeShaders;

type
  [TestFixture]
  [Category('D3Sound')]
  TTestD3SoundWorld = class
  strict private
    FRig: TD3SoundRig;
    FEmitter: ID3SoundEmitter;
    procedure PlayAt(const AShader: AnsiString; const AMeters: Single; const AListenerId: Integer = 100);
    function Left(const AFrame: Integer): Integer;
    function Right(const AFrame: Integer): Integer;
  public
    /// <summary>A rig with a constant sample of 10000, a ramp and a stereo sample</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeAttenuareConLaDistanzaAlQuadrato;
    [Test]
    procedure DovrebbeSuonarePienoDentroLaDistanzaMinima;
    [Test]
    procedure NonDovrebbeSentirsiOltreLaDistanzaMassima;
    [Test]
    procedure NonDovrebbeSpazializzareIlSuonoDellAscoltatore;
    [Test]
    procedure DovrebbeTacereUnSuonoPrivatoPerGliAltri;
    [Test]
    procedure DovrebbeSentireASinistraUnSuonoASinistra;
    [Test]
    procedure DovrebbeRipetereIlCampioneInLoop;
    [Test]
    procedure DovrebbeTenereSeparatiICanaliDiUnCampioneStereo;
    [Test]
    procedure DovrebbeAbbassareIlVolumeInDecibel;
    [Test]
    procedure DovrebbeAnticipareISuoniSeIlTempoDelGiocoSalta;
    [Test]
    procedure DovrebbeRifiutareUnaClasseDiSuoniFuoriIntervallo;
    [Test]
    procedure DovrebbeSvuotareGliEmettitoriPerUnaMappaNuova;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Decl.Sound.Types,
  DelphiDoom.Audio.D3.Types, DelphiDoom.D3Sound.Types;

const
  SAMPLE_VALUE = 10000;
  // s_globalFraction: an omnidirectional sound goes to both speakers at 0.8 of its volume
  GLOBAL_FRACTION = 0.8;
  DISTANCE_TOLERANCE = 0.02;

procedure TTestD3SoundWorld.Setup;
begin
  FRig := TD3SoundRig.Create;
  FRig.Files.SetFile('sound/tone.wav', TD3SoundMemoryFiles.MakeWav(44100, 1, 44100, SAMPLE_VALUE));
  FRig.Files.SetFile('sound/ramp.wav', TD3SoundMemoryFiles.MakeRampWav(100, 1000));
  FRig.Files.SetFile('sound/stereo.wav', TD3SoundMemoryFiles.MakeWav(44100, 2, 44100, SAMPLE_VALUE));
  // one meter of full volume, eleven of range
  FRig.Shaders.Add('omni', TD3FakeShaderSource.Parms(1, 11, SSF_OMNIDIRECTIONAL), ['sound/tone.wav']);
  FRig.Shaders.Add('directional', TD3FakeShaderSource.Parms(1, 11), ['sound/tone.wav']);
  FRig.Shaders.Add('private', TD3FakeShaderSource.Parms(1, 11, SSF_OMNIDIRECTIONAL or SSF_PRIVATE_SOUND),
    ['sound/tone.wav']);
  FRig.Shaders.Add('ramp', TD3FakeShaderSource.Parms(1, 11, SSF_OMNIDIRECTIONAL or SSF_LOOPING), ['sound/ramp.wav']);
  FRig.Shaders.Add('stereo', TD3FakeShaderSource.Parms(1, 11), ['sound/stereo.wav']);
  FRig.Shaders.Add('quiet', TD3FakeShaderSource.Parms(1, 11, SSF_OMNIDIRECTIONAL, -6), ['sound/tone.wav']);
  FEmitter := FRig.World.AllocSoundEmitter;
end;

procedure TTestD3SoundWorld.TearDown;
begin
  FEmitter := nil;
  FreeAndNil(FRig);
end;

procedure TTestD3SoundWorld.PlayAt(const AShader: AnsiString; const AMeters: Single; const AListenerId: Integer);
var
  LDoomUnits: Single;
begin
  // the listener is at the origin and looks along x: the sound is on y, the left of the listener
  LDoomUnits := AMeters / D3_DOOM_TO_METERS;
  FEmitter.UpdateEmitter(TIdVec3.Create(0, LDoomUnits, 0), AListenerId, Default(TSoundShaderParms));
  Assert.IsTrue(FEmitter.StartSound(AShader, 1, 0, 0) > 0, 'avviato');
  // the sound starts in the next block, the first one mixed after the start
  FRig.MixNextBlock;
end;

function TTestD3SoundWorld.Left(const AFrame: Integer): Integer;
begin
  Result := FRig.Output.Last[AFrame * 2];
end;

function TTestD3SoundWorld.Right(const AFrame: Integer): Integer;
begin
  Result := FRig.Output.Last[AFrame * 2 + 1];
end;

procedure TTestD3SoundWorld.DovrebbeAttenuareConLaDistanzaAlQuadrato;
var
  LFraction: Double;
  LExpected: Double;
begin
  // s_quadraticFalloff: ( 1 - ( 6 - 1 ) / ( 11 - 1 ) )^2 = 0.25
  PlayAt('omni', 6);
  LFraction := 1 - (6 - 1) / (11 - 1);
  LExpected := SAMPLE_VALUE * GLOBAL_FRACTION * LFraction * LFraction;
  Assert.AreEqual(LExpected, Left(0), LExpected * DISTANCE_TOLERANCE);
  Assert.AreEqual(LExpected, Right(4095), LExpected * DISTANCE_TOLERANCE);
  Assert.AreEqual(1, FRig.System.ActiveSounds);
end;

procedure TTestD3SoundWorld.DovrebbeSuonarePienoDentroLaDistanzaMinima;
begin
  PlayAt('omni', 0.5);
  Assert.AreEqual(Trunc(SAMPLE_VALUE * Single(GLOBAL_FRACTION)), Left(0));
  Assert.AreEqual(Left(0), Right(100));
end;

procedure TTestD3SoundWorld.NonDovrebbeSentirsiOltreLaDistanzaMassima;
begin
  PlayAt('omni', 12);
  Assert.AreEqual(0, Left(0));
  Assert.AreEqual(0, FRig.System.ActiveSounds, 'niente da aggiungere');
end;

procedure TTestD3SoundWorld.NonDovrebbeSpazializzareIlSuonoDellAscoltatore;
begin
  // the listener of the rig has the id 1: its own sounds are global
  PlayAt('omni', 12, 1);
  Assert.AreEqual(Trunc(SAMPLE_VALUE * Single(GLOBAL_FRACTION)), Left(0));
end;

procedure TTestD3SoundWorld.DovrebbeTacereUnSuonoPrivatoPerGliAltri;
begin
  PlayAt('private', 0.5);
  Assert.AreEqual(0, Left(0));
end;

procedure TTestD3SoundWorld.DovrebbeSentireASinistraUnSuonoASinistra;
begin
  PlayAt('directional', 0.5);
  Assert.IsTrue(Left(0) > Right(0), Format('%d %d', [Left(0), Right(0)]));
  // s_minVolume2: the far ear keeps a quarter
  Assert.AreEqual(Trunc(SAMPLE_VALUE * 0.25), Right(0), 1);
end;

procedure TTestD3SoundWorld.DovrebbeRipetereIlCampioneInLoop;
begin
  PlayAt('ramp', 0.5);
  Assert.AreEqual(Trunc(1000 * Single(GLOBAL_FRACTION)), Left(0));
  Assert.AreEqual(Left(0), Left(100), 'il campione ricomincia');
  Assert.AreEqual(Trunc(1050 * Single(GLOBAL_FRACTION)), Left(150));
  FRig.MixNextBlock;
  // the second block starts at 4096 = 40 loops and 96 samples
  Assert.AreEqual(Trunc(1096 * Single(GLOBAL_FRACTION)), Left(0));
end;

procedure TTestD3SoundWorld.DovrebbeTenereSeparatiICanaliDiUnCampioneStereo;
begin
  // a stereo sample is always omnidirectional: left to the left, right to the right
  PlayAt('stereo', 0.5);
  Assert.AreEqual(Trunc(SAMPLE_VALUE * Single(GLOBAL_FRACTION)), Left(0));
  Assert.AreEqual(-Trunc(SAMPLE_VALUE * Single(GLOBAL_FRACTION)), Right(0));
end;

procedure TTestD3SoundWorld.DovrebbeAbbassareIlVolumeInDecibel;
var
  LExpected: Double;
begin
  // -6 dB: 2^( -1 ) from the table of dB2Scale
  PlayAt('quiet', 0.5);
  LExpected := SAMPLE_VALUE * GLOBAL_FRACTION * 0.5;
  Assert.AreEqual(LExpected, Left(0), 2);
end;

procedure TTestD3SoundWorld.DovrebbeAnticipareISuoniSeIlTempoDelGiocoSalta;
begin
  FEmitter.UpdateEmitter(TIdVec3.Create(0, 0, 0), 100, Default(TSoundShaderParms));
  FEmitter.StartSound('omni', 1, 0, 0);
  // the game jumps by a second (a skipped cinematic): the start goes back by 44100
  FRig.World.PlaceListener(TIdVec3.Create(0, 0, 0), TIdMat3.Identity, 1, 1000, 'test');
  Assert.AreEqual(4096 - 44100, FRig.World.Emitter(FEmitter.Index).Channels[0].Trigger44kHzTime);
  Assert.AreEqual(1000, FRig.World.GameMsec);
end;

procedure TTestD3SoundWorld.DovrebbeRifiutareUnaClasseDiSuoniFuoriIntervallo;
begin
  Assert.WillRaise(
    procedure
    begin
      FRig.World.FadeSoundClasses(D3_SOUND_MAX_CLASSES, -10, 1);
    end, ED3SoundException);
  FRig.World.FadeSoundClasses(0, -10, 1);
end;

procedure TTestD3SoundWorld.DovrebbeSvuotareGliEmettitoriPerUnaMappaNuova;
begin
  FEmitter.UpdateEmitter(TIdVec3.Create(0, 0, 0), 100, Default(TSoundShaderParms));
  FEmitter.StartSound('omni', 1, 0, 0);
  Assert.AreEqual(1, FRig.World.GetStatistics.Emitters);
  Assert.AreEqual(1, FRig.World.GetStatistics.PlayingChannels);
  FRig.World.ClearAllSoundEmitters;
  Assert.AreEqual(0, FRig.World.GetStatistics.Emitters);
  Assert.AreEqual(0, FRig.World.GetStatistics.PlayingChannels);
  Assert.IsFalse(FEmitter.CurrentlyPlaying);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3SoundWorld);

end.
