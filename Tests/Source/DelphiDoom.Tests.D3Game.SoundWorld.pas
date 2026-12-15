{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the entities in the sound    }
{  world                                                                       }
{                                                                              }
{  The map rig with a sound world on synthetic samples: an entity gets an      }
{  emitter at its first sound, the script hears the length, a sound that does  }
{  not loop ends when the listener is placed after its length, the emitter     }
{  goes with the map, the listener follows the player. No C++ parity.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.SoundWorld;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Sound.Support,
  DelphiDoom.Tests.D3Sound.MemoryFiles, DelphiDoom.Tests.D3Sound.FakeShaders;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSoundWorld = class
  strict private
    FSound: TD3SoundRig;
    FRig: TD3MapRig;
    procedure Load(const AEntities: AnsiString);
    function Find(const AName: AnsiString): TD3Entity;
    procedure PlaceListener;
  public
    /// <summary>A sound world with rig_loop and rig_shot, and a map rig that plays in it</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the two rigs, the game first</summary>
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareUnEmettitoreAllaPrimaVoce;
    [Test]
    procedure DovrebbeRestituireLaDurataDelSuono;
    [Test]
    procedure DovrebbeFinireUnColpoDopoLaSuaDurata;
    [Test]
    procedure DovrebbeFermareIlSuonoNelMondo;
    [Test]
    procedure DovrebbeLiberareGliEmettitoriConLaMappa;
    [Test]
    procedure DovrebbePortareAlMondoLeChiaviDiSuonoDellEntita;
    [Test]
    procedure DovrebbeMettereLAscoltatoreSulGiocatore;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3, DelphiDoom.Decl.Sound.Types,
  DelphiDoom.D3Sound.Types,
  DelphiDoom.D3Sound.Emitter, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.SoundListenerRunner;

const
  SMapName = 'w';
  SSpeaker = '{'#10'"classname" "speaker"'#10'"name" "speaker1"'#10'"origin" "0 -300 16"'#10;

procedure TTestD3GameSoundWorld.Setup;
begin
  FSound := TD3SoundRig.Create;
  // half a second, and a tenth of a second that loops
  FSound.Files.SetFile('sound/shot.wav', TD3SoundMemoryFiles.MakeWav(44100, 1, 22050, 1000));
  FSound.Files.SetFile('sound/loop.wav', TD3SoundMemoryFiles.MakeWav(44100, 1, 4410, 1000));
  FSound.Shaders.Add('rig_shot', TD3FakeShaderSource.Parms(1, 10), ['sound/shot.wav']);
  FSound.Shaders.Add('rig_loop', TD3FakeShaderSource.Parms(1, 10, SSF_LOOPING), ['sound/loop.wav']);
  FRig := TD3MapRig.Create(FSound.World);
end;

procedure TTestD3GameSoundWorld.TearDown;
begin
  FreeAndNil(FRig);
  FreeAndNil(FSound);
end;

procedure TTestD3GameSoundWorld.Load(const AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, 'void main() {}'#10, True);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(True) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GameSoundWorld.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsNotNull(Result, string(AName));
end;

procedure TTestD3GameSoundWorld.PlaceListener;
begin
  FSound.World.PlaceListener(TIdVec3.Create(0, 0, 0), TIdMat3.Identity, 1, FRig.Game.Time, 'test');
end;

procedure TTestD3GameSoundWorld.DovrebbeDareUnEmettitoreAllaPrimaVoce;
begin
  Load(SSpeaker + '"s_shader" "rig_loop"'#10'}'#10);
  Assert.IsNotNull(Find('speaker1').WorldSoundEmitter);
  Assert.AreEqual(1, FSound.World.GetStatistics.Emitters);
  Assert.AreEqual(1, FSound.World.GetStatistics.PlayingChannels);
  // the state of the game is there too
  Assert.AreEqual(1, Find('speaker1').SoundEmitter.Count);
end;

procedure TTestD3GameSoundWorld.DovrebbeRestituireLaDurataDelSuono;
var
  LLength: Integer;
begin
  Load(SSpeaker + '"s_shader" "rig_loop"'#10'"s_waitfortrigger" "1"'#10'}'#10);
  Assert.IsTrue(Find('speaker1').StartSoundShader('rig_shot', D3_SND_CHANNEL_ANY, 0, LLength));
  Assert.AreEqual(500, LLength);
end;

procedure TTestD3GameSoundWorld.DovrebbeFinireUnColpoDopoLaSuaDurata;
var
  LBlock: Integer;
begin
  Load(SSpeaker + '"s_shader" "rig_shot"'#10'}'#10);
  // the game alone forgets a sound that does not loop at once; the world keeps it for its length
  Assert.IsTrue(Find('speaker1').SoundCurrentlyPlaying, 'in suono');
  for LBlock := 1 to 7 do
    FSound.MixNextBlock;
  PlaceListener;
  Assert.IsFalse(Find('speaker1').SoundCurrentlyPlaying, 'finito dopo mezzo secondo');
end;

procedure TTestD3GameSoundWorld.DovrebbeFermareIlSuonoNelMondo;
begin
  Load(SSpeaker + '"s_shader" "rig_loop"'#10'}'#10);
  Find('speaker1').StopSound(D3_SND_CHANNEL_ANY);
  Assert.AreEqual(0, FSound.World.GetStatistics.PlayingChannels);
end;

procedure TTestD3GameSoundWorld.DovrebbeLiberareGliEmettitoriConLaMappa;
begin
  Load(SSpeaker + '"s_shader" "rig_loop"'#10'}'#10);
  FRig.Runner.UnloadMap;
  Assert.AreEqual(0, FSound.World.GetStatistics.Emitters);
  Assert.AreEqual(0, FSound.World.GetStatistics.PlayingChannels);
end;

procedure TTestD3GameSoundWorld.DovrebbePortareAlMondoLeChiaviDiSuonoDellEntita;
var
  LEntity: TD3Entity;
  LLocal: TD3SoundEmitterLocal;
begin
  Load(SSpeaker + '"s_shader" "rig_loop"'#10'"s_maxdistance" "30"'#10'"s_volume" "-4"'#10'}'#10);
  LEntity := Find('speaker1');
  LLocal := FSound.World.Emitter(LEntity.WorldSoundEmitter.Index);
  // refSound.listenerId = entityNumber + 1; the origin of the physics
  Assert.AreEqual(LEntity.EntityNumber + 1, LLocal.ListenerId);
  Assert.AreEqual(Single(-300), LLocal.Space.Origin.Y);
  Assert.AreEqual(Single(30), LLocal.Channels[0].Parms.MaxDistance);
  Assert.AreEqual(Single(1), LLocal.Channels[0].Parms.MinDistance, 'quella dello shader');
  Assert.AreEqual(Single(-4), LLocal.Channels[0].Parms.Volume);
end;

procedure TTestD3GameSoundWorld.DovrebbeMettereLAscoltatoreSulGiocatore;
var
  LRunner: TD3SoundListenerRunner;
  LPlayer: TD3Entity;
begin
  Load('');
  FRig.Game.SpawnPlayer(0);
  LPlayer := FRig.Game.GetLocalPlayer;
  Assert.IsNotNull(LPlayer, 'il giocatore');
  LRunner := TD3SoundListenerRunner.Create(nil, FSound.World, FRig.Game);
  try
    LRunner.PlaceListener;
  finally
    LRunner.Free;
  end;
  Assert.AreEqual(LPlayer.EntityNumber + 1, FSound.World.ListenerPrivateId);
  Assert.AreEqual(FRig.Game.Time, FSound.World.GameMsec);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameSoundWorld);

end.
