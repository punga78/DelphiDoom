{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idSound and the sounds of    }
{  the entities without audio                                                  }
{                                                                              }
{  A game on a synthetic map with a level script and two sound shaders         }
{  (rig_loop loops, rig_shot does not). No C++ parity.                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Sound;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Sound, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameSound = class
  strict private
    FRig: TD3MapRig;
    class function SpeakerText(const AKeys: AnsiString): AnsiString; static;
    class function StaticText(const AKeys: AnsiString): AnsiString; static;
    procedure Load(const AScript, AEntities: AnsiString);
    function Speaker: TD3Sound;
    function Voices(const AName: AnsiString): Integer;
    procedure Activate;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>A speaker with no s_waitfortrigger starts at the spawn</summary>
    [Test]
    procedure DovrebbeSuonareDallaNascita;
    /// <summary>A looping speaker goes off and on with every activate</summary>
    [Test]
    procedure DovrebbeAlternareConLAttivazione;
    /// <summary>s_waitfortrigger</summary>
    [Test]
    procedure DovrebbeAttendereLAttivazione;
    /// <summary>The s_looping key loops a shader that does not</summary>
    [Test]
    procedure DovrebbeRipetereConLaChiaveSLooping;
    /// <summary>With no sample read a sound that does not loop is over at once</summary>
    [Test]
    procedure NonDovrebbeRestareInSuonoUnoShaderSenzaLoop;
    /// <summary>wait: the sound starts again every wait seconds</summary>
    [Test]
    procedure DovrebbeRisuonareDopoWait;
    /// <summary>activate on a speaker with wait stops the timer</summary>
    [Test]
    procedure DovrebbeFermareIlTimerConLAttivazione;
    /// <summary>random not smaller than wait is brought under it, with a warning</summary>
    [Test]
    procedure DovrebbeAvvisareSeRandomNonEMinoreDiWait;
    /// <summary>On and Off from a script</summary>
    [Test]
    procedure DovrebbeObbedireAOnEOff;
    /// <summary>startSoundShader and stopSound of any entity</summary>
    [Test]
    procedure DovrebbeSuonareSuUnEntitaQualunqueDalloScript;
    /// <summary>A start with no s_diversity draws one number of the game</summary>
    [Test]
    procedure DovrebbeEstrarreUnNumeroAdOgniAvvio;
    /// <summary>With s_diversity nothing is drawn</summary>
    [Test]
    procedure NonDovrebbeEstrarreConSDiversity;
    /// <summary>idSound::SetSound: another shader frees the emitter and plays the new one</summary>
    [Test]
    procedure SetSoundDovrebbeSuonareIlNuovoShader;
    /// <summary>idSound::SetSound of the same shader keeps the emitter and does not start it again</summary>
    [Test]
    procedure SetSoundDelloStessoShaderNonDovrebbeRiavviare;
    /// <summary>idSound::SetSound waits for the trigger with s_waitfortrigger</summary>
    [Test]
    procedure SetSoundConWaitForTriggerNonDovrebbeSuonare;
    /// <summary>The shader of SetSound goes into the save</summary>
    [Test]
    procedure IlSalvataggioDovrebbeTenereLoShaderDiSetSound;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Random, DelphiDoom.D3Game.SaveGame.Intf,
  DelphiDoom.Tests.D3Game.FakeSaveClasses;

const
  SMapName = 'n';
  SNoScript = 'void main() {}'#10;
  SDeclarations =
    'scriptEvent void Off();'#10 +
    'scriptEvent void On();'#10 +
    'scriptEvent float startSoundShader( string shaderName, float channel );'#10 +
    'scriptEvent void stopSound( float channel, float netSync );'#10;
  SLoop = '"s_shader" "rig_loop"'#10;
  SShot = '"s_shader" "rig_shot"'#10;
  SWaitKeys = SLoop + '"wait" "0.5"'#10;
  // the frames are of 16 ms and Load runs two
  FRAMES_PAST_HALF_A_SECOND = 40;
  FLOAT_TOLERANCE = 0.000001;

class function TTestD3GameSound.SpeakerText(const AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "speaker"'#10'"name" "speaker1"'#10'"origin" "0 -300 16"'#10 + AKeys + '}'#10;
end;

class function TTestD3GameSound.StaticText(const AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_static"'#10'"name" "static1"'#10'"origin" "0 -200 16"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GameSound.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameSound.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameSound.Load(const AScript, AEntities: AnsiString);
begin
  FRig.AddMap(SMapName, SDeclarations + AScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GameSound.Speaker: TD3Sound;
begin
  Assert.IsTrue(FRig.Game.FindEntity('speaker1') is TD3Sound, 'speaker1');
  Result := TD3Sound(FRig.Game.FindEntity('speaker1'));
end;

function TTestD3GameSound.Voices(const AName: AnsiString): Integer;
begin
  Assert.IsNotNull(FRig.Game.FindEntity(AName), string(AName));
  Result := 0;
  if Assigned(FRig.Game.FindEntity(AName).SoundEmitter) then
    Result := FRig.Game.FindEntity(AName).SoundEmitter.Count;
end;

procedure TTestD3GameSound.Activate;
begin
  Speaker.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil);
end;

procedure TTestD3GameSound.DovrebbeSuonareDallaNascita;
begin
  Load(SNoScript, SpeakerText(SLoop));
  Assert.AreEqual(1, Voices('speaker1'));
  Assert.AreEqual('rig_loop', string(Speaker.SoundEmitter[0].Shader));
end;

procedure TTestD3GameSound.DovrebbeAlternareConLAttivazione;
begin
  Load(SNoScript, SpeakerText(SLoop));
  Activate;
  Assert.AreEqual(0, Voices('speaker1'));
  Activate;
  Assert.AreEqual(1, Voices('speaker1'));
end;

procedure TTestD3GameSound.DovrebbeAttendereLAttivazione;
begin
  Load(SNoScript, SpeakerText(SLoop + '"s_waitfortrigger" "1"'#10));
  Assert.AreEqual(0, Voices('speaker1'));
  Activate;
  Assert.AreEqual(1, Voices('speaker1'));
end;

procedure TTestD3GameSound.DovrebbeRipetereConLaChiaveSLooping;
begin
  Load(SNoScript, SpeakerText(SShot + '"s_looping" "1"'#10));
  Assert.AreEqual(1, Voices('speaker1'));
end;

procedure TTestD3GameSound.NonDovrebbeRestareInSuonoUnoShaderSenzaLoop;
begin
  Load(SNoScript, SpeakerText(SShot));
  Assert.IsNotNull(Speaker.SoundEmitter, 'il suono e'' partito');
  Assert.AreEqual(0, Voices('speaker1'));
  Activate;
  Assert.AreEqual(0, Voices('speaker1'));
end;

procedure TTestD3GameSound.DovrebbeRisuonareDopoWait;
begin
  Load(SNoScript, SpeakerText(SWaitKeys));
  Assert.IsTrue(Speaker.TimerOn);
  Assert.AreEqual(1, Voices('speaker1'));
  FRig.Frames(FRAMES_PAST_HALF_A_SECOND);
  Assert.AreEqual(2, Voices('speaker1'));
end;

procedure TTestD3GameSound.DovrebbeFermareIlTimerConLAttivazione;
begin
  Load(SNoScript, SpeakerText(SWaitKeys));
  Activate;
  Assert.IsFalse(Speaker.TimerOn);
  FRig.Frames(FRAMES_PAST_HALF_A_SECOND);
  Assert.AreEqual(1, Voices('speaker1'));
end;

procedure TTestD3GameSound.DovrebbeAvvisareSeRandomNonEMinoreDiWait;
begin
  Load(SNoScript, SpeakerText(SWaitKeys + '"random" "1"'#10));
  Assert.Contains(FRig.Scripts.Warnings, 'has random >= wait');
end;

procedure TTestD3GameSound.DovrebbeObbedireAOnEOff;
begin
  Load('void main() { $speaker1.Off(); sys.wait( 1 ); $speaker1.On(); }'#10, SpeakerText(SLoop));
  Assert.AreEqual(0, Voices('speaker1'), FRig.Scripts.Warnings);
  FRig.Frames(FRAMES_PAST_HALF_A_SECOND * 2);
  Assert.AreEqual(1, Voices('speaker1'), FRig.Scripts.Warnings);
end;

procedure TTestD3GameSound.DovrebbeSuonareSuUnEntitaQualunqueDalloScript;
begin
  Load('void main() { $static1.startSoundShader( "rig_loop", 1 ); sys.wait( 1 ); $static1.stopSound( 1, 0 ); }'#10,
    StaticText(''));
  Assert.AreEqual(1, Voices('static1'), FRig.Scripts.Warnings);
  Assert.AreEqual(1, FRig.Game.FindEntity('static1').SoundEmitter[0].Channel);
  FRig.Frames(FRAMES_PAST_HALF_A_SECOND * 2);
  Assert.AreEqual(0, Voices('static1'), FRig.Scripts.Warnings);
end;

procedure TTestD3GameSound.DovrebbeEstrarreUnNumeroAdOgniAvvio;
var
  LRandom: TIdRandom;
begin
  Load(SNoScript, SpeakerText(SLoop));
  LRandom := TIdRandom.Create(0);
  LRandom.RandomFloat;
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

procedure TTestD3GameSound.NonDovrebbeEstrarreConSDiversity;
var
  LRandom: TIdRandom;
begin
  Load(SNoScript, SpeakerText(SLoop + '"s_diversity" "0.5"'#10));
  LRandom := TIdRandom.Create(0);
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

procedure TTestD3GameSound.SetSoundDovrebbeSuonareIlNuovoShader;
begin
  // rig_shot is over at once (no sample read): the loop of SetSound is the only voice
  Load(SNoScript, SpeakerText(SShot));
  Speaker.SetSound('rig_loop');
  Assert.AreEqual('rig_loop', string(Speaker.RefSound.Shader));
  Assert.AreEqual(1, Voices('speaker1'), 'the old emitter is gone, the new shader plays');
  Assert.AreEqual('rig_loop', string(Speaker.SoundEmitter[0].Shader));
end;

procedure TTestD3GameSound.SetSoundDelloStessoShaderNonDovrebbeRiavviare;
var
  LEmitter: TObject;
begin
  Load(SNoScript, SpeakerText(SLoop));
  LEmitter := Speaker.SoundEmitter;
  Speaker.SetSound('RIG_LOOP');
  Assert.IsTrue(LEmitter = Speaker.SoundEmitter, 'the same emitter (the names of the decls have no case)');
  Assert.AreEqual(1, Voices('speaker1'), 'it plays already: not started again');
end;

procedure TTestD3GameSound.SetSoundConWaitForTriggerNonDovrebbeSuonare;
begin
  Load(SNoScript, SpeakerText(SShot + '"s_waitfortrigger" "1"'#10));
  Speaker.SetSound('rig_loop');
  Assert.AreEqual(0, Voices('speaker1'));
  Activate;
  Assert.AreEqual(1, Voices('speaker1'));
  Assert.AreEqual('rig_loop', string(Speaker.SoundEmitter[0].Shader), 'the trigger plays the new shader');
end;

procedure TTestD3GameSound.IlSalvataggioDovrebbeTenereLoShaderDiSetSound;
var
  LStream: TMemoryStream;
  LRestore: ID3RestoreGame;
begin
  Load(SNoScript, SpeakerText(SLoop));
  Speaker.SetSound('rig_shot');
  LStream := TMemoryStream.Create;
  try
    TD3Sound.SaveClass(Speaker, TD3FakeSaveClasses.CreateSave(LStream));
    // the speaker spawned again has the shader of its keys
    Speaker.SetSound('rig_loop');
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    TD3Sound.RestoreClass(Speaker, LRestore);
    Assert.AreEqual('rig_shot', string(Speaker.RefSound.Shader));
  finally
    LRestore := nil;
    LStream.Free;
  end;
end;

end.
