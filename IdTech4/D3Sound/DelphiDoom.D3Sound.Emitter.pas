{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the sounds of one entity                   }
{                                                                              }
{  Port of Doom 3 (id Software): idSoundEmitterLocal (sound\snd_emitter.cpp:   }
{  Clear, OverrideParms, CheckForCompletion, Spatialize, UpdateEmitter, Free,  }
{  StartSound, ModifySound, StopSound, FadeSound, CurrentlyPlaying, Index),    }
{  without OpenAL, demos, slow motion, shakes and amplitude.                   }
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
unit DelphiDoom.D3Sound.Emitter;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Decl.Sound.Types, DelphiDoom.Audio.SoundSample.Types,
  DelphiDoom.Audio.D3.Types, DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Intf, DelphiDoom.D3Sound.Shader,
  DelphiDoom.D3Sound.Channel, DelphiDoom.D3Sound.EmitterHost.Intf;

type
  /// <summary>
  ///   idSoundEmitterLocal: eight channels, where the emitter is and the parms of its entity. It is counted: the world
  ///   keeps a reference for as long as it lives and an entity one until it frees the emitter. The world is held
  ///   without counting and is taken away (<c>Detach</c>) when it goes: from then on nothing starts.
  /// </summary>
  TD3SoundEmitterLocal = class(TInterfacedObject, ID3SoundEmitter)
  strict private
    [unsafe] FHost: ID3SoundEmitterHost;
    FIndex: Integer;
    FRemoveStatus: Integer;
    FListenerId: Integer;
    FParms: TSoundShaderParms;
    FSpace: TD3EmitterSpace;
    FPlaying: Boolean;
    FHasShakes: Boolean;
    FChannels: array[0..D3_SOUND_MAX_CHANNELS - 1] of TD3SoundChannel;
    function GetChannel(const AIndex: Integer): PD3SoundChannel;
    function PickSample(const AShader: TD3SoundShader; const AChoice: Integer): TSoundSample;
    function CanStart(const AShader: TD3SoundShader; const AStart44kHz: Integer): Boolean;
    function FreeChannel: Integer;
    procedure OverrideChannel(const AChannel: Integer);
  public
    /// <summary>An emitter of that world (nil: the place holder of slot 0)</summary>
    constructor Create(const AHost: ID3SoundEmitterHost);
    /// <summary>idSoundEmitterLocal::OverrideParms: a value of AOver that is not zero wins, the flags add up</summary>
    class function OverrideParms(const ABase, AOver: TSoundShaderParms): TSoundShaderParms; static;
    /// <summary>idSoundEmitterLocal::Clear: no sound, free to be given out again</summary>
    procedure Clear;
    /// <summary>Given out by the world: slot and status <c>ALIVE</c></summary>
    procedure Allocate(const AIndex: Integer);
    /// <summary>The world goes away: nothing reaches it any more</summary>
    procedure Detach;
    /// <summary>idSoundEmitterLocal::CheckForCompletion: the sounds that do not loop end after their length</summary>
    procedure CheckForCompletion(const ACurrent44kHzTime: Integer);
    /// <summary>idSoundEmitterLocal::Spatialize: the largest range of the channels that are on, then the distance</summary>
    procedure Spatialize;
    /// <summary>idSoundEmitterLocal::UpdateEmitter</summary>
    procedure UpdateEmitter(const AOrigin: TIdVec3; const AListenerId: Integer; const AParms: TSoundShaderParms);
    /// <summary>idSoundEmitterLocal::StartSound by name</summary>
    function StartSound(const AShader: AnsiString; const AChannel: Integer; const ADiversity: Single;
      const AFlags: Integer; const AAllowSlow: Boolean = True): Integer;
    /// <summary>idSoundEmitterLocal::StartSound with the shader found: the length in milliseconds, 0 if nothing started</summary>
    function StartShader(const AShader: TD3SoundShader; const AChannel: Integer; const ADiversity: Single;
      const AFlags: Integer; const AAllowSlow: Boolean): Integer;
    /// <summary>idSoundEmitterLocal::ModifySound</summary>
    procedure ModifySound(const AChannel: Integer; const AParms: TSoundShaderParms);
    /// <summary>idSoundEmitterLocal::StopSound</summary>
    procedure StopSound(const AChannel: Integer);
    /// <summary>idSoundEmitterLocal::FadeSound: to is in dB, over in seconds</summary>
    procedure FadeSound(const AChannel: Integer; const ATo, AOverSeconds: Single);
    /// <summary>idSoundEmitterLocal::CurrentlyPlaying</summary>
    function CurrentlyPlaying: Boolean;
    /// <summary>idSoundEmitterLocal::Free</summary>
    procedure FreeEmitter(const AImmediate: Boolean);
    /// <summary>idSoundEmitterLocal::Index</summary>
    function Index: Integer;
    /// <summary>The channels (0..7), to be mixed by the world</summary>
    property Channels[const AIndex: Integer]: PD3SoundChannel read GetChannel;
    /// <summary>removeStatus: one of the <c>D3_REMOVE_STATUS_*</c></summary>
    property RemoveStatus: Integer read FRemoveStatus;
    /// <summary>listenerId</summary>
    property ListenerId: Integer read FListenerId;
    /// <summary>Origin, distances and where the sound is heard from</summary>
    property Space: TD3EmitterSpace read FSpace;
    /// <summary>playing</summary>
    property Playing: Boolean read FPlaying;
    /// <summary>hasShakes</summary>
    property HasShakes: Boolean read FHasShakes;
  end;

implementation

const
  // MIXBUFFER_SAMPLES: a sound starts in the next block of the mixing
  D3_MIX_BLOCK = 4096;
  // PRIMARYFREQ / 1000 of MillisecondsToSamples
  D3_SAMPLES_PER_MILLISECOND = D3_PRIMARYFREQ div 1000;

{ TD3SoundEmitterLocal }

constructor TD3SoundEmitterLocal.Create(const AHost: ID3SoundEmitterHost);
begin
  inherited Create;
  FHost := AHost;
  Clear;
end;

class function TD3SoundEmitterLocal.OverrideParms(const ABase, AOver: TSoundShaderParms): TSoundShaderParms;
begin
  if AOver.MinDistance <> 0 then
    Result.MinDistance := AOver.MinDistance
  else
    Result.MinDistance := ABase.MinDistance;
  if AOver.MaxDistance <> 0 then
    Result.MaxDistance := AOver.MaxDistance
  else
    Result.MaxDistance := ABase.MaxDistance;
  if AOver.Shakes <> 0 then
    Result.Shakes := AOver.Shakes
  else
    Result.Shakes := ABase.Shakes;
  if AOver.Volume <> 0 then
    Result.Volume := AOver.Volume
  else
    Result.Volume := ABase.Volume;
  if AOver.SoundClass <> 0 then
    Result.SoundClass := AOver.SoundClass
  else
    Result.SoundClass := ABase.SoundClass;
  Result.SoundShaderFlags := ABase.SoundShaderFlags or AOver.SoundShaderFlags;
end;

function TD3SoundEmitterLocal.GetChannel(const AIndex: Integer): PD3SoundChannel;
begin
  Result := @FChannels[AIndex];
end;

procedure TD3SoundEmitterLocal.Clear;
var
  LIndex: Integer;
  LOrigin: TIdVec3;
begin
  for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
    FChannels[LIndex].Clear;
  FRemoveStatus := D3_REMOVE_STATUS_SAMPLEFINISHED;
  FPlaying := False;
  FHasShakes := False;
  // the origin is not cleared by the original, only the distances; 10 meters is the range of an emitter at rest
  LOrigin := FSpace.Origin;
  FSpace := TD3EmitterSpace.Init(LOrigin, 10.0);
  FParms := Default(TSoundShaderParms);
end;

procedure TD3SoundEmitterLocal.Allocate(const AIndex: Integer);
begin
  Clear;
  FIndex := AIndex;
  FRemoveStatus := D3_REMOVE_STATUS_ALIVE;
end;

procedure TD3SoundEmitterLocal.Detach;
begin
  FHost := nil;
end;

procedure TD3SoundEmitterLocal.CheckForCompletion(const ACurrent44kHzTime: Integer);
var
  LIndex: Integer;
  LChannel: PD3SoundChannel;
  LHasActive: Boolean;
begin
  LHasActive := False;
  FHasShakes := False;
  if FPlaying then
    for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
    begin
      LChannel := @FChannels[LIndex];
      if not LChannel.TriggerState or not Assigned(LChannel.SoundShader) then
        Continue;
      // see if this channel has completed
      if ((LChannel.Parms.SoundShaderFlags and SSF_LOOPING) = 0) and
        (LChannel.Trigger44kHzTime + LChannel.LeadinSample.Length44kHzSamples < ACurrent44kHzTime) then
      begin
        LChannel.Stop;
        Continue;
      end;
      LHasActive := True;
      if LChannel.Parms.Shakes > 0 then
        FHasShakes := True;
    end;
  // mark the entire sound emitter as non-playing if there aren't any active channels
  if not LHasActive then
  begin
    FPlaying := False;
    // this can now be reused by the next request for a new soundEmitter
    if FRemoveStatus = D3_REMOVE_STATUS_WAITSAMPLEFINISHED then
      FRemoveStatus := D3_REMOVE_STATUS_SAMPLEFINISHED;
  end;
end;

procedure TD3SoundEmitterLocal.Spatialize;
var
  LIndex: Integer;
begin
  // the maximum distance of all the playing channels
  FSpace.MaxDistance := 0;
  for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
    if FChannels[LIndex].TriggerState and (FChannels[LIndex].Parms.MaxDistance > FSpace.MaxDistance) then
      FSpace.MaxDistance := FChannels[LIndex].Parms.MaxDistance;
  if Assigned(FHost) then
    FHost.Spatialize(FSpace);
end;

procedure TD3SoundEmitterLocal.UpdateEmitter(const AOrigin: TIdVec3; const AListenerId: Integer;
  const AParms: TSoundShaderParms);
begin
  FSpace.Origin := AOrigin;
  FListenerId := AListenerId;
  FParms := AParms;
end;

procedure TD3SoundEmitterLocal.FreeEmitter(const AImmediate: Boolean);
begin
  if FRemoveStatus <> D3_REMOVE_STATUS_ALIVE then
    Exit;
  if not AImmediate then
    FRemoveStatus := D3_REMOVE_STATUS_WAITSAMPLEFINISHED
  else
    Clear;
end;

function TD3SoundEmitterLocal.PickSample(const AShader: TD3SoundShader; const AChoice: Integer): TSoundSample;
begin
  Result := AShader.Leadin(AChoice);
  if not Assigned(Result) then
    Result := AShader.Entry(AChoice);
end;

function TD3SoundEmitterLocal.CanStart(const AShader: TD3SoundShader; const AStart44kHz: Integer): Boolean;
var
  LIndex: Integer;
begin
  for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
    if FChannels[LIndex].TriggerState and (FChannels[LIndex].SoundShader = AShader) then
    begin
      // PLAY_ONCE sounds will never be restarted while they are running (checked by the caller); never play the
      // same sound twice with the same starting time, even if they are on different channels
      if FChannels[LIndex].Trigger44kHzTime = AStart44kHz then
        Exit(False);
    end;
  Result := True;
end;

procedure TD3SoundEmitterLocal.OverrideChannel(const AChannel: Integer);
var
  LIndex: Integer;
begin
  // kill the first sound that is playing on this channel
  for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
    if FChannels[LIndex].TriggerState and Assigned(FChannels[LIndex].SoundShader) and
      (FChannels[LIndex].TriggerChannel = AChannel) then
    begin
      FChannels[LIndex].Stop;
      Break;
    end;
end;

function TD3SoundEmitterLocal.FreeChannel: Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
    if not FChannels[LIndex].TriggerState then
      Exit(LIndex);
  Result := -1;
end;

function TD3SoundEmitterLocal.StartSound(const AShader: AnsiString; const AChannel: Integer;
  const ADiversity: Single; const AFlags: Integer; const AAllowSlow: Boolean): Integer;
begin
  if not Assigned(FHost) then
    Exit(0);
  Result := StartShader(FHost.FindShader(AShader), AChannel, ADiversity, AFlags, AAllowSlow);
end;

function TD3SoundEmitterLocal.StartShader(const AShader: TD3SoundShader; const AChannel: Integer;
  const ADiversity: Single; const AFlags: Integer; const AAllowSlow: Boolean): Integer;
var
  LParms: TSoundShaderParms;
  LStart44kHz: Integer;
  LProduct: Single;
  LChoice: Integer;
  LSample: TSoundSample;
  LIndex: Integer;
  LChannel: PD3SoundChannel;
  LLength: Integer;
  LShift: Single;
  LMilliseconds: Single;
begin
  Result := 0;
  if not Assigned(AShader) or not Assigned(FHost) then
    Exit;
  // the shader parms, overridden by those of the entity
  LParms := OverrideParms(AShader.Parms, FParms);
  LParms.SoundShaderFlags := LParms.SoundShaderFlags or AFlags;
  // this is the sample time it will be first mixed
  LStart44kHz := FHost.GetCurrent44kHzTime + D3_MIX_BLOCK;
  if AShader.NumEntries = 0 then
    Exit;

  // pick a sound from the list based on the passed diversity
  LProduct := ADiversity * AShader.NumEntries;
  LChoice := Trunc(LProduct);
  if (LChoice < 0) or (LChoice >= AShader.NumEntries) then
    LChoice := 0;
  // bump the choice if the exact sound was just played and we are NO_DUPS (any channel, on or off)
  if (LParms.SoundShaderFlags and SSF_NO_DUPS) <> 0 then
  begin
    LSample := PickSample(AShader, LChoice);
    for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
      if FChannels[LIndex].LeadinSample = LSample then
      begin
        LChoice := (LChoice + 1) mod AShader.NumEntries;
        Break;
      end;
  end;
  if (LParms.SoundShaderFlags and SSF_PLAY_ONCE) <> 0 then
    for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
      if FChannels[LIndex].TriggerState and (FChannels[LIndex].SoundShader = AShader) then
        Exit;
  if not CanStart(AShader, LStart44kHz) then
    Exit;
  if AChannel <> D3_SCHANNEL_ANY then
    OverrideChannel(AChannel);
  // find a free channel to play the sound on
  LIndex := FreeChannel;
  if LIndex < 0 then
    Exit;

  LChannel := @FChannels[LIndex];
  LChannel.LeadinSample := PickSample(AShader, LChoice);
  LChannel.DisallowSlow := not AAllowSlow;
  // the sound will start mixing in the next async mix block
  LChannel.Triggered := True;
  LChannel.Trigger44kHzTime := LStart44kHz;
  LChannel.Parms := LParms;
  LChannel.TriggerGame44kHzTime := FHost.GetGame44kHzTime;
  LChannel.SoundShader := AShader;
  LChannel.TriggerChannel := AChannel;
  LChannel.Start;
  // we need to start updating the def and mixing it in
  FPlaying := True;
  // spatialize it immediately, so it will start the next mix block even if that happens before the next PlaceOrigin
  Spatialize;

  // the length of the sound in milliseconds
  LLength := LChannel.LeadinSample.Length44kHzSamples;
  if LChannel.LeadinSample.Format.Channels = 2 then
    LLength := LLength div 2;
  // a looping sound of no length would start at the diversity: the test is on the length, so it never moves
  if ((LChannel.Parms.SoundShaderFlags and SSF_LOOPING) <> 0) and (LChannel.LeadinSample.Length44kHzSamples = 0) then
  begin
    LShift := ADiversity * LLength;
    LChannel.Trigger44kHzTime := Trunc(LChannel.Trigger44kHzTime - LShift) and not 7;
    LChannel.TriggerGame44kHzTime := Trunc(LChannel.TriggerGame44kHzTime - LShift) and not 7;
  end;
  LMilliseconds := 1000 / D3_PRIMARYFREQ;
  LMilliseconds := LLength * LMilliseconds;
  Result := Trunc(LMilliseconds);
end;

procedure TD3SoundEmitterLocal.ModifySound(const AChannel: Integer; const AParms: TSoundShaderParms);
var
  LIndex: Integer;
begin
  for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
  begin
    if not FChannels[LIndex].TriggerState then
      Continue;
    if (AChannel <> D3_SCHANNEL_ANY) and (FChannels[LIndex].TriggerChannel <> AChannel) then
      Continue;
    FChannels[LIndex].Parms := OverrideParms(FChannels[LIndex].Parms, AParms);
  end;
end;

procedure TD3SoundEmitterLocal.StopSound(const AChannel: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
  begin
    if not FChannels[LIndex].TriggerState then
      Continue;
    if (AChannel <> D3_SCHANNEL_ANY) and (FChannels[LIndex].TriggerChannel <> AChannel) then
      Continue;
    FChannels[LIndex].Stop;
    FChannels[LIndex].LeadinSample := nil;
    FChannels[LIndex].SoundShader := nil;
  end;
end;

procedure TD3SoundEmitterLocal.FadeSound(const AChannel: Integer; const ATo, AOverSeconds: Single);
var
  LStart44kHz: Integer;
  LLength44kHz: Integer;
  LMilliseconds: Single;
  LIndex: Integer;
  LChannel: PD3SoundChannel;
begin
  if not Assigned(FHost) then
    Exit;
  LStart44kHz := FHost.GetCurrent44kHzTime + D3_MIX_BLOCK;
  // MillisecondsToSamples( over * 1000 ): the float becomes an int on the call
  LMilliseconds := AOverSeconds * 1000;
  LLength44kHz := Trunc(LMilliseconds) * D3_SAMPLES_PER_MILLISECOND;
  for LIndex := 0 to D3_SOUND_MAX_CHANNELS - 1 do
  begin
    LChannel := @FChannels[LIndex];
    if not LChannel.TriggerState then
      Continue;
    if (AChannel <> D3_SCHANNEL_ANY) and (LChannel.TriggerChannel <> AChannel) then
      Continue;
    // if it is already fading to this volume at this rate, don't change it
    if (LChannel.ChannelFade.FadeEndVolume = ATo) and
      (LChannel.ChannelFade.FadeEnd44kHz - LChannel.ChannelFade.FadeStart44kHz = LLength44kHz) then
      Continue;
    LChannel.ChannelFade.FadeStartVolume := LChannel.ChannelFade.FadeDbAt44kHz(LStart44kHz);
    LChannel.ChannelFade.FadeStart44kHz := LStart44kHz;
    LChannel.ChannelFade.FadeEnd44kHz := LStart44kHz + LLength44kHz;
    LChannel.ChannelFade.FadeEndVolume := ATo;
  end;
end;

function TD3SoundEmitterLocal.CurrentlyPlaying: Boolean;
begin
  Result := FPlaying;
end;

function TD3SoundEmitterLocal.Index: Integer;
begin
  Result := FIndex;
end;

end.
