{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - emitters, listener and mixing              }
{                                                                              }
{  Port of Doom 3 (id Software): idSoundWorldLocal (sound\snd_world.cpp:       }
{  Init, Shutdown, ClearAllSoundEmitters, AllocLocalSoundEmitter,              }
{  AllocSoundEmitter, MixLoop, PlaceListener, ForegroundUpdate,                }
{  OffsetSoundTime, StopAllSounds, Pause, UnPause, FadeSoundClasses and the    }
{  software path of AddChannelContribution), without OpenAL, EFX, demos,       }
{  AVI, slow motion, shakes, the sound meter and the debug drawing.            }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Sound.World;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Audio.D3.Types, DelphiDoom.Audio.D3.Intf, DelphiDoom.Audio.D3.ChannelGain,
  DelphiDoom.Audio.D3.PortalSpatializer, DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Intf,
  DelphiDoom.D3Sound.Fade, DelphiDoom.D3Sound.Shader, DelphiDoom.D3Sound.ShaderSource.Intf,
  DelphiDoom.D3Sound.Clock.Intf, DelphiDoom.D3Sound.EmitterHost.Intf, DelphiDoom.D3Sound.Channel,
  DelphiDoom.D3Sound.Emitter;

type
  /// <summary>
  ///   idSoundWorldLocal: the emitters (slot 0 is a place holder that is never given out), the listener, the fades
  ///   of the sound classes and the mixing of a block of 4096 samples. The emitters belong to the world and are
  ///   counted: an entity may keep one after the world is gone, it then does nothing. The clock, the gain and the
  ///   shader source are not owned; the portals may be nil (no render world: every sound is heard in a straight
  ///   line). Not thread safe: the program mixes on the thread of the game
  /// </summary>
  TD3SoundWorld = class(TInterfacedObject, ID3SoundWorld, ID3SoundEmitterHost)
  strict private
    // the system keeps the world: the clock is held without counting and let go by DetachSystem
    [unsafe] FClock: ID3SoundClock;
    FGain: TD3ChannelGainCalculator;
    FShaders: ID3SoundShaderSource;
    FPortals: ID3PortalWorld;
    FSpatializer: TD3PortalSpatializer;
    FEmitters: TList<TD3SoundEmitterLocal>;
    FListenerAxis: TIdMat3;
    FListenerPrivateId: Integer;
    FListenerAreaName: AnsiString;
    FGameMsec: Integer;
    FGame44kHz: Integer;
    FPause44kHz: Integer;
    FSoundClassFade: array[0..D3_SOUND_MAX_CLASSES - 1] of TD3SoundFade;
    FInputSamples: TArray<Single>;
    function AllocLocalSoundEmitter: TD3SoundEmitterLocal;
    function AddChannelContribution(const AEmitter: TD3SoundEmitterLocal; const AChannel: PD3SoundChannel;
      const ACurrent44kHz, ANumSpeakers: Integer; const AMixBuffer: PSingle): Boolean;
  public
    /// <summary>idSoundWorldLocal::Init: the listener at the origin, area 0, slot 0 taken</summary>
    constructor Create(const AClock: ID3SoundClock; const AGain: TD3ChannelGainCalculator;
      const AShaders: ID3SoundShaderSource; const APortals: ID3PortalWorld);
    /// <summary>idSoundWorldLocal::Shutdown: the emitters let go of the world</summary>
    destructor Destroy; override;
    /// <summary>The system goes: the time of the mixing reads 0 and nothing is mixed any more</summary>
    procedure DetachSystem;
    { ID3SoundWorld }
    /// <summary>idSoundWorldLocal::AllocSoundEmitter</summary>
    function AllocSoundEmitter: ID3SoundEmitter;
    /// <summary>idSoundWorldLocal::PlaceListener (nothing while paused)</summary>
    procedure PlaceListener(const AOrigin: TIdVec3; const AAxis: TIdMat3; const AListenerId, AGameTime: Integer;
      const AAreaName: AnsiString);
    /// <summary>idSoundWorldLocal::ClearAllSoundEmitters</summary>
    procedure ClearAllSoundEmitters;
    /// <summary>idSoundWorldLocal::StopAllSounds</summary>
    procedure StopAllSounds;
    /// <summary>idSoundWorldLocal::FadeSoundClasses; a class out of 0..3 raises, as the error of the original</summary>
    procedure FadeSoundClasses(const ASoundClass: Integer; const ATo, AOverSeconds: Single);
    /// <summary>The emitters and the sounds that are on</summary>
    function GetStatistics: TD3SoundWorldStatistics;
    { ID3SoundEmitterHost }
    /// <summary>The time of the mixing of the sound system</summary>
    function GetCurrent44kHzTime: Integer;
    /// <summary>game44kHz</summary>
    function GetGame44kHzTime: Integer;
    /// <summary>The shader of that name, nil if none</summary>
    function FindShader(const AName: AnsiString): TD3SoundShader;
    /// <summary>Distance and virtual origin of an emitter from the listener</summary>
    procedure Spatialize(var ASpace: TD3EmitterSpace);
    { the rest of idSoundWorldLocal }
    /// <summary>
    ///   idSoundWorldLocal::ForegroundUpdate: the sounds that have finished, where the others are heard from
    /// </summary>
    procedure ForegroundUpdate(const ACurrent44kHzTime: Integer);
    /// <summary>
    ///   idSoundWorldLocal::MixLoop: adds the channels that are on to the block (4096 frames of ANumSpeakers floats,
    ///   2 or 6) of the time ACurrent44kHz. The channels that added something (soundStats.activeSounds)
    /// </summary>
    function MixLoop(const ACurrent44kHz, ANumSpeakers: Integer; const AMixBuffer: PSingle): Integer;
    /// <summary>idSoundWorldLocal::OffsetSoundTime: moves the start of every sound that is on</summary>
    procedure OffsetSoundTime(const AOffset44kHz: Integer);
    /// <summary>idSoundWorldLocal::Pause: the listener does not move and the sounds keep their place</summary>
    procedure Pause;
    /// <summary>idSoundWorldLocal::UnPause: the sounds start again from where they were</summary>
    procedure UnPause;
    /// <summary>The emitter of a slot (0 is the place holder)</summary>
    function Emitter(const AIndex: Integer): TD3SoundEmitterLocal;
    /// <summary>The slots, the place holder included</summary>
    function EmitterSlots: Integer;
    /// <summary>listenerArea</summary>
    function ListenerArea: Integer;
    /// <summary>listenerPrivateId</summary>
    property ListenerPrivateId: Integer read FListenerPrivateId;
    /// <summary>listenerAreaName, in lower case</summary>
    property ListenerAreaName: AnsiString read FListenerAreaName;
    /// <summary>gameMsec</summary>
    property GameMsec: Integer read FGameMsec;
  end;

implementation

uses
  DelphiDoom.Audio.D3.SpeakerMixer;

const
  SBadSoundClass = 'idSoundWorldLocal::FadeSoundClasses: bad soundClass %d';
  // MIXBUFFER_SAMPLES
  D3_MIX_BLOCK = 4096;
  // a jump of the time of the game beyond this many milliseconds kills the sounds that were playing
  D3_GAME_TIME_JUMP = 500;

{ TD3SoundWorld }

constructor TD3SoundWorld.Create(const AClock: ID3SoundClock; const AGain: TD3ChannelGainCalculator;
  const AShaders: ID3SoundShaderSource; const APortals: ID3PortalWorld);
var
  LIndex: Integer;
begin
  inherited Create;
  FClock := AClock;
  FGain := AGain;
  FShaders := AShaders;
  FPortals := APortals;
  FSpatializer := TD3PortalSpatializer.Create(APortals, AGain.Cvars);
  FSpatializer.SetListener(TIdVec3.Create(0, 0, 0), 0);
  FListenerAxis := TIdMat3.Identity;
  FListenerAreaName := 'undefined';
  FPause44kHz := -1;
  for LIndex := 0 to D3_SOUND_MAX_CLASSES - 1 do
    FSoundClassFade[LIndex].Clear;
  FEmitters := TList<TD3SoundEmitterLocal>.Create;
  // fill in the 0 index spot
  FEmitters.Add(TD3SoundEmitterLocal.Create(nil));
  IInterface(FEmitters[0])._AddRef;
  // a stereo block
  SetLength(FInputSamples, D3_MIX_BLOCK * 2);
end;

destructor TD3SoundWorld.Destroy;
var
  LEmitter: TD3SoundEmitterLocal;
begin
  if Assigned(FEmitters) then
    for LEmitter in FEmitters do
    begin
      LEmitter.Detach;
      IInterface(LEmitter)._Release;
    end;
  FEmitters.Free;
  FSpatializer.Free;
  inherited Destroy;
end;

procedure TD3SoundWorld.DetachSystem;
begin
  FClock := nil;
  FGain := nil;
end;

function TD3SoundWorld.AllocLocalSoundEmitter: TD3SoundEmitterLocal;
var
  LIndex: Integer;
begin
  // never use the 0 index spot: a completed and freed spot first
  for LIndex := 1 to FEmitters.Count - 1 do
    if FEmitters[LIndex].RemoveStatus >= D3_REMOVE_STATUS_SAMPLEFINISHED then
    begin
      Result := FEmitters[LIndex];
      Result.Allocate(LIndex);
      Exit;
    end;
  // append a brand new one
  Result := TD3SoundEmitterLocal.Create(Self);
  IInterface(Result)._AddRef;
  FEmitters.Add(Result);
  Result.Allocate(FEmitters.Count - 1);
end;

function TD3SoundWorld.AllocSoundEmitter: ID3SoundEmitter;
begin
  Result := AllocLocalSoundEmitter;
end;

procedure TD3SoundWorld.ClearAllSoundEmitters;
var
  LEmitter: TD3SoundEmitterLocal;
begin
  for LEmitter in FEmitters do
    LEmitter.Clear;
end;

procedure TD3SoundWorld.StopAllSounds;
var
  LEmitter: TD3SoundEmitterLocal;
begin
  for LEmitter in FEmitters do
    LEmitter.StopSound(D3_SCHANNEL_ANY);
end;

procedure TD3SoundWorld.OffsetSoundTime(const AOffset44kHz: Integer);
var
  LEmitter: TD3SoundEmitterLocal;
  LIndex: Integer;
  LChannel: PD3SoundChannel;
begin
  for LEmitter in FEmitters do
    for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
    begin
      LChannel := LEmitter.Channels[LIndex];
      if LChannel.TriggerState then
        Inc(LChannel.Trigger44kHzTime, AOffset44kHz);
    end;
end;

procedure TD3SoundWorld.Pause;
begin
  // the original only warns: a second pause keeps the first time
  if FPause44kHz >= 0 then
    Exit;
  FPause44kHz := GetCurrent44kHzTime;
end;

procedure TD3SoundWorld.UnPause;
begin
  // the original only warns
  if FPause44kHz < 0 then
    Exit;
  OffsetSoundTime(GetCurrent44kHzTime - FPause44kHz);
  FPause44kHz := -1;
end;

procedure TD3SoundWorld.PlaceListener(const AOrigin: TIdVec3; const AAxis: TIdMat3; const AListenerId,
  AGameTime: Integer; const AAreaName: AnsiString);
var
  LCurrent44kHz: Integer;
  LJump: Single;
  LTime: Single;
  LArea: Integer;
begin
  if FPause44kHz >= 0 then
    Exit;
  LCurrent44kHz := GetCurrent44kHzTime;
  // a cinematic skipped through makes the time of the game jump while the mixing does not: the sounds that were
  // playing would go on from the old time, so their start goes back by the jump
  if AGameTime > FGameMsec + D3_GAME_TIME_JUMP then
  begin
    LJump := AGameTime - FGameMsec;
    LJump := LJump * 0.001;
    LJump := LJump * 44100.0;
    OffsetSoundTime(-Trunc(LJump));
  end;
  FGameMsec := AGameTime;
  // the normal 16 msec / frame: FtoiFast rounds to the nearest
  LTime := FGameMsec * 0.001;
  LTime := LTime * 44100.0;
  FGame44kHz := Round(LTime);
  FListenerPrivateId := AListenerId;
  FListenerAxis := AAxis;
  FListenerAreaName := AnsiString(LowerCase(string(AAreaName)));
  if Assigned(FPortals) then
    LArea := FPortals.PointInArea(AOrigin)
  else
    LArea := 0;
  FSpatializer.SetListener(AOrigin, LArea);
  if LArea < 0 then
    Exit;
  ForegroundUpdate(LCurrent44kHz);
end;

procedure TD3SoundWorld.ForegroundUpdate(const ACurrent44kHzTime: Integer);
var
  LIndex: Integer;
  LEmitter: TD3SoundEmitterLocal;
begin
  for LIndex := 1 to FEmitters.Count - 1 do
  begin
    LEmitter := FEmitters[LIndex];
    if LEmitter.RemoveStatus >= D3_REMOVE_STATUS_SAMPLEFINISHED then
      Continue;
    // see if our last channel just finished
    LEmitter.CheckForCompletion(ACurrent44kHzTime);
    if not LEmitter.Playing then
      Continue;
    // update virtual origin / distance, etc
    LEmitter.Spatialize;
  end;
end;

procedure TD3SoundWorld.FadeSoundClasses(const ASoundClass: Integer; const ATo, AOverSeconds: Single);
var
  LMilliseconds: Single;
  LLength44kHz: Integer;
  LStart44kHz: Integer;
begin
  if (ASoundClass < 0) or (ASoundClass >= D3_SOUND_MAX_CLASSES) then
    raise ED3SoundException.CreateFmt(SBadSoundClass, [ASoundClass]);
  LMilliseconds := AOverSeconds * 1000;
  LLength44kHz := Trunc(LMilliseconds) * (D3_PRIMARYFREQ div 1000);
  // if it is already fading to this volume at this rate, don't change it
  if (FSoundClassFade[ASoundClass].FadeEndVolume = ATo) and
    (FSoundClassFade[ASoundClass].FadeEnd44kHz - FSoundClassFade[ASoundClass].FadeStart44kHz = LLength44kHz) then
    Exit;
  LStart44kHz := GetCurrent44kHzTime + D3_MIX_BLOCK;
  FSoundClassFade[ASoundClass].FadeStartVolume := FSoundClassFade[ASoundClass].FadeDbAt44kHz(LStart44kHz);
  FSoundClassFade[ASoundClass].FadeStart44kHz := LStart44kHz;
  FSoundClassFade[ASoundClass].FadeEnd44kHz := LStart44kHz + LLength44kHz;
  FSoundClassFade[ASoundClass].FadeEndVolume := ATo;
end;

function TD3SoundWorld.GetStatistics: TD3SoundWorldStatistics;
var
  LIndex: Integer;
  LChannelIndex: Integer;
  LEmitter: TD3SoundEmitterLocal;
begin
  Result := Default(TD3SoundWorldStatistics);
  for LIndex := 1 to FEmitters.Count - 1 do
  begin
    LEmitter := FEmitters[LIndex];
    if LEmitter.RemoveStatus < D3_REMOVE_STATUS_SAMPLEFINISHED then
      Inc(Result.Emitters);
    if LEmitter.Playing then
      Inc(Result.PlayingEmitters);
    for LChannelIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
      if LEmitter.Channels[LChannelIndex].TriggerState then
        Inc(Result.PlayingChannels);
  end;
end;

function TD3SoundWorld.GetCurrent44kHzTime: Integer;
begin
  if Assigned(FClock) then
    Result := FClock.GetCurrent44kHzTime
  else
    Result := 0;
end;

function TD3SoundWorld.GetGame44kHzTime: Integer;
begin
  Result := FGame44kHz;
end;

function TD3SoundWorld.FindShader(const AName: AnsiString): TD3SoundShader;
begin
  if not Assigned(FShaders) then
    Exit(nil);
  Result := FShaders.FindShader(AName);
end;

procedure TD3SoundWorld.Spatialize(var ASpace: TD3EmitterSpace);
begin
  FSpatializer.Spatialize(ASpace);
end;

function TD3SoundWorld.Emitter(const AIndex: Integer): TD3SoundEmitterLocal;
begin
  Result := FEmitters[AIndex];
end;

function TD3SoundWorld.EmitterSlots: Integer;
begin
  Result := FEmitters.Count;
end;

function TD3SoundWorld.ListenerArea: Integer;
begin
  Result := FSpatializer.ListenerArea;
end;

function TD3SoundWorld.MixLoop(const ACurrent44kHz, ANumSpeakers: Integer; const AMixBuffer: PSingle): Integer;
var
  LIndex: Integer;
  LChannelIndex: Integer;
  LEmitter: TD3SoundEmitterLocal;
  LChannel: PD3SoundChannel;
begin
  Result := 0;
  // if noclip flying outside the world, leave silence
  if FSpatializer.ListenerArea = -1 then
    Exit;
  for LIndex := 1 to FEmitters.Count - 1 do
  begin
    LEmitter := FEmitters[LIndex];
    // if no channels are active, do nothing
    if not LEmitter.Playing then
      Continue;
    for LChannelIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
    begin
      LChannel := LEmitter.Channels[LChannelIndex];
      if not LChannel.TriggerState then
        Continue;
      if AddChannelContribution(LEmitter, LChannel, ACurrent44kHz, ANumSpeakers, AMixBuffer) then
        Inc(Result);
    end;
  end;
end;

function TD3SoundWorld.AddChannelContribution(const AEmitter: TD3SoundEmitterLocal; const AChannel: PD3SoundChannel;
  const ACurrent44kHz, ANumSpeakers: Integer; const AMixBuffer: PSingle): Boolean;
var
  LInput: TD3ChannelInput;
  LGain: TD3ChannelGain;
  LOffset: Integer;
  LStereo: Boolean;
  LSpace: TD3EmitterSpace;
  LClass: Integer;
begin
  Result := False;
  // fetch the actual wave file and see if it's valid; the shader might be gone with a stopped sound
  if not Assigned(FGain) or not Assigned(AChannel.LeadinSample) or not Assigned(AChannel.SoundShader) then
    Exit;
  LSpace := AEmitter.Space;
  LInput := Default(TD3ChannelInput);
  LInput.SoundShaderFlags := AChannel.Parms.SoundShaderFlags;
  LInput.VolumeDb := AChannel.Parms.Volume;
  LInput.MinDistance := AChannel.Parms.MinDistance;
  LInput.MaxDistance := AChannel.Parms.MaxDistance;
  LInput.SpeakerMask := AChannel.SoundShader.SpeakerMask;
  LInput.LeadinVolumeDb := AChannel.SoundShader.LeadinVolume;
  LInput.SampleChannels := AChannel.LeadinSample.Format.Channels;
  LInput.SampleIsDefault := AChannel.LeadinSample.IsDefault;
  LInput.SampleLength44kHz := AChannel.LeadinSample.Length44kHzSamples;
  LInput.Current44kHz := ACurrent44kHz;
  LInput.Trigger44kHzTime := AChannel.Trigger44kHzTime;
  LInput.ChannelFadeDb := AChannel.ChannelFade.FadeDbAt44kHz(ACurrent44kHz);
  // the original indexes the array with the class as it is; a class out of range fades nothing here
  LClass := AChannel.Parms.SoundClass;
  if (LClass >= 0) and (LClass < D3_SOUND_MAX_CLASSES) then
    LInput.ClassFadeDb := FSoundClassFade[LClass].FadeDbAt44kHz(ACurrent44kHz);
  LInput.DisallowSlow := AChannel.DisallowSlow;
  LInput.EmitterOrigin := LSpace.Origin;
  LInput.SpatializedOrigin := LSpace.SpatializedOrigin;
  LInput.RealDistance := LSpace.RealDistance;
  LInput.Distance := LSpace.Distance;
  LInput.EmitterListenerId := AEmitter.ListenerId;
  LInput.ListenerPrivateId := FListenerPrivateId;
  LInput.ListenerPosition := FSpatializer.ListenerMeters;
  LInput.ListenerAxis := FListenerAxis;
  LInput.NumSpeakers := ANumSpeakers;
  LGain := FGain.Calculate(LInput, AChannel.MixState);
  if not LGain.Audible then
    Exit;

  // fetch the sound from the cache as 44kHz, 16 bit samples
  LOffset := ACurrent44kHz - AChannel.Trigger44kHzTime;
  LStereo := AChannel.LeadinSample.Format.Channels = 2;
  if LStereo then
    AChannel.GatherChannelSamples(LOffset * 2, D3_MIX_BLOCK * 2, @FInputSamples[0])
  else
    AChannel.GatherChannelSamples(LOffset, D3_MIX_BLOCK, @FInputSamples[0]);
  TD3SpeakerMixer.Mix(ANumSpeakers, LStereo, AMixBuffer, @FInputSamples[0], AChannel.MixState.LastV, LGain.Ears);
  AChannel.MixState.LastV := LGain.Ears;
  AChannel.Triggered := False;
  Result := True;
end;

end.
