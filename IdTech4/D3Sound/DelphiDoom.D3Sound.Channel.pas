{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - a channel of an emitter                    }
{                                                                              }
{  Port of Doom 3 (id Software): idSoundChannel (sound\snd_local.h,            }
{  sound\snd_emitter.cpp: Clear, Start, Stop, GatherChannelSamples), without   }
{  OpenAL and without the slow motion channel.                                 }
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
unit DelphiDoom.D3Sound.Channel;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  DelphiDoom.Decl.Sound.Types, DelphiDoom.Audio.SoundSample.Types, DelphiDoom.Audio.D3.ChannelGain,
  DelphiDoom.D3Sound.Fade, DelphiDoom.D3Sound.Shader;

type
  /// <summary>
  ///   idSoundChannel: one sound of an emitter. <c>TriggerState</c> says it is on; the sample, the shader and the
  ///   channel stay after <c>Stop</c> (the original compares the last sample of every channel, on or off, to avoid
  ///   playing it twice in a row). The samples and the shader belong to the cache and to the shader source
  /// </summary>
  TD3SoundChannel = record
    /// <summary>triggerState: the sound is on</summary>
    TriggerState: Boolean;
    /// <summary>triggered: started and not mixed yet</summary>
    Triggered: Boolean;
    /// <summary>trigger44kHzTime: the time of the mixing of its first sample</summary>
    Trigger44kHzTime: Integer;
    /// <summary>triggerGame44kHzTime: the time of the game when it started</summary>
    TriggerGame44kHzTime: Integer;
    /// <summary>parms: those of the shader with those of the emitter over them</summary>
    Parms: TSoundShaderParms;
    /// <summary>leadinSample: the sample that plays first (the only one if the sound does not loop)</summary>
    LeadinSample: TSoundSample;
    /// <summary>triggerChannel: the channel the game asked for</summary>
    TriggerChannel: Integer;
    /// <summary>soundShader</summary>
    SoundShader: TD3SoundShader;
    /// <summary>channelFade</summary>
    ChannelFade: TD3SoundFade;
    /// <summary>diversity</summary>
    Diversity: Single;
    /// <summary>lastVolume and lastV: what the mixing keeps from one block to the next</summary>
    MixState: TD3ChannelState;
    /// <summary>disallowSlow</summary>
    DisallowSlow: Boolean;
    /// <summary>idSoundChannel::Clear</summary>
    procedure Clear;
    /// <summary>idSoundChannel::Start</summary>
    procedure Start;
    /// <summary>idSoundChannel::Stop</summary>
    procedure Stop;
    /// <summary>
    ///   idSoundChannel::GatherChannelSamples: ACount44k floats from AOffset44k (in floats: twice the frames of a
    ///   stereo sample): zeros before the start, the lead-in, then, for a looping sound, the first sample of the
    ///   shader again and again; zeros after the end otherwise
    /// </summary>
    procedure GatherChannelSamples(const AOffset44k, ACount44k: Integer; const ADest: PSingle);
  end;

  /// <summary>A pointer to a channel of an emitter</summary>
  PD3SoundChannel = ^TD3SoundChannel;

implementation

uses
  DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Decoder;

{$POINTERMATH ON}

{ TD3SoundChannel }

procedure TD3SoundChannel.Clear;
begin
  Stop;
  SoundShader := nil;
  MixState := Default(TD3ChannelState);
  TriggerChannel := D3_SCHANNEL_ANY;
  ChannelFade.Clear;
  Diversity := 0;
  LeadinSample := nil;
  Trigger44kHzTime := 0;
  Parms := Default(TSoundShaderParms);
  Triggered := False;
end;

procedure TD3SoundChannel.Start;
begin
  TriggerState := True;
end;

procedure TD3SoundChannel.Stop;
begin
  TriggerState := False;
end;

procedure TD3SoundChannel.GatherChannelSamples(const AOffset44k, ACount44k: Integer; const ADest: PSingle);
var
  LDest: PSingle;
  LOffset: Integer;
  LCount: Integer;
  LLength: Integer;
  LLeadin: TSoundSample;
  LLoop: TSoundSample;
  LTotal: Integer;
begin
  LDest := ADest;
  LOffset := AOffset44k;
  LCount := ACount44k;
  // negative offset times will just zero fill
  if LOffset < 0 then
  begin
    LLength := -LOffset;
    if LLength > LCount then
      LLength := LCount;
    FillChar(LDest^, LLength * SizeOf(Single), 0);
    Inc(LDest, LLength);
    Dec(LCount, LLength);
    Inc(LOffset, LLength);
  end;

  // grab part of the leadin sample
  LLeadin := LeadinSample;
  if not Assigned(LLeadin) or (LOffset < 0) or (LCount <= 0) then
  begin
    if LCount > 0 then
      FillChar(LDest^, LCount * SizeOf(Single), 0);
    Exit;
  end;
  if LOffset < LLeadin.Length44kHzSamples then
  begin
    LLength := LLeadin.Length44kHzSamples - LOffset;
    if LLength > LCount then
      LLength := LCount;
    TD3SampleDecoder.Decode(LLeadin, LOffset, LLength, LDest);
    Inc(LDest, LLength);
    Dec(LCount, LLength);
    Inc(LOffset, LLength);
  end;

  // if not looping, zero fill any remaining spots
  if not Assigned(SoundShader) or ((Parms.SoundShaderFlags and SSF_LOOPING) = 0) then
  begin
    if LCount > 0 then
      FillChar(LDest^, LCount * SizeOf(Single), 0);
    Exit;
  end;

  // fill the remainder with looped samples
  LLoop := SoundShader.Entry(0);
  if not Assigned(LLoop) or (LLoop.Length44kHzSamples <= 0) then
  begin
    // the original divides by the length: a sample of no length is silence here
    if LCount > 0 then
      FillChar(LDest^, LCount * SizeOf(Single), 0);
    Exit;
  end;
  Dec(LOffset, LLeadin.Length44kHzSamples);
  while LCount > 0 do
  begin
    LTotal := LLoop.Length44kHzSamples;
    LOffset := LOffset mod LTotal;
    LLength := LTotal - LOffset;
    if LLength > LCount then
      LLength := LCount;
    TD3SampleDecoder.Decode(LLoop, LOffset, LLength, LDest);
    Inc(LDest, LLength);
    Dec(LCount, LLength);
    Inc(LOffset, LLength);
  end;
end;

end.
