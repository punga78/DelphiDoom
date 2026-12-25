{******************************************************************************}
{                                                                              }
{  DelphiDoom: audio library - 3D sound of Doom 3, shared types                }
{                                                                              }
{  Port of the data of sound\sound.h, snd_local.h, snd_system.cpp (the cvars   }
{  and their defaults), renderer\RenderWorld.h (exitPortal_t) and what         }
{  AddChannelContribution reads and writes of a channel (snd_world.cpp).       }
{  Based on the Doom 3 GPL Source Code (id Software). This unit is derived     }
{  from it and is therefore available under the GNU General Public License,    }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later. Copyright (C) 1999-2011 id Software LLC.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Audio.D3.Types;

{$I DelphiDoom.Audio.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3;

const
  /// <summary>DOOM_TO_METERS: sound.h</summary>
  D3_DOOM_TO_METERS: Single = 0.0254;
  /// <summary>METERS_TO_DOOM: 1.0f / DOOM_TO_METERS</summary>
  D3_METERS_TO_DOOM: Single = 1.0 / 0.0254;
  /// <summary>SND_EPSILON: below this a volume always multiplies to zero</summary>
  D3_SND_EPSILON: Single = 1.0 / 32768.0;
  /// <summary>MIXBUFFER_SAMPLES: the samples of a mixing block</summary>
  D3_MIXBUFFER_SAMPLES = 4096;
  /// <summary>MAX_PORTAL_TRACE_DEPTH: how many portals a sound goes through</summary>
  D3_MAX_PORTAL_TRACE_DEPTH = 10;

  /// <summary>PS_BLOCK_VIEW and PS_BLOCK_AIR of RenderWorld.h: a portal that blocks them occludes sound</summary>
  D3_PS_BLOCK_VIEW = 1;
  D3_PS_BLOCK_AIR = 4;

  /// <summary>The soundShaderFlags of sound.h (the values of <c>DelphiDoom.Decl.Sound.Types</c>)</summary>
  D3_SSF_PRIVATE_SOUND = 1 shl 0;
  D3_SSF_ANTI_PRIVATE_SOUND = 1 shl 1;
  D3_SSF_NO_OCCLUSION = 1 shl 2;
  D3_SSF_GLOBAL = 1 shl 3;
  D3_SSF_OMNIDIRECTIONAL = 1 shl 4;
  D3_SSF_LOOPING = 1 shl 5;
  D3_SSF_PLAY_ONCE = 1 shl 6;
  D3_SSF_UNCLAMPED = 1 shl 7;
  D3_SSF_NO_FLICKER = 1 shl 8;
  D3_SSF_NO_DUPS = 1 shl 9;

type
  /// <summary>The cvars of the sound system that the 3D mixing reads (snd_system.cpp, with the defaults)</summary>
  TD3SoundCvars = record
    /// <summary>s_volume_dB</summary>
    VolumeDb: Single;
    /// <summary>s_quadraticFalloff</summary>
    QuadraticFalloff: Boolean;
    /// <summary>s_useOcclusion</summary>
    UseOcclusion: Boolean;
    /// <summary>s_doorDistanceAdd: the distance added when a sound goes through a portal that blocks view or air</summary>
    DoorDistanceAdd: Single;
    /// <summary>s_dotbias6</summary>
    DotBias6: Single;
    /// <summary>s_minVolume6</summary>
    MinVolume6: Single;
    /// <summary>s_dotbias2</summary>
    DotBias2: Single;
    /// <summary>s_minVolume2</summary>
    MinVolume2: Single;
    /// <summary>s_spatializationDecay</summary>
    SpatializationDecay: Single;
    /// <summary>s_subFraction: the volume of the subwoofer in 5.1</summary>
    SubFraction: Single;
    /// <summary>s_globalFraction: the volume to all speakers when not spatialized</summary>
    GlobalFraction: Single;
    /// <summary>s_clipVolumes</summary>
    ClipVolumes: Boolean;
    /// <summary>s_playDefaultSound: a beep for missing sounds</summary>
    PlayDefaultSound: Boolean;
    /// <summary>s_slowAttenuate</summary>
    SlowAttenuate: Boolean;
    /// <summary>The values the original engine gives to the cvars at start up (quadratic falloff, occlusion on, door distance 150, ...)</summary>
    class function Defaults: TD3SoundCvars; static;
  end;

  /// <summary>
  ///   exitPortal_t: a portal of the render world between two areas, with the polygon of its opening (the points of
  ///   <c>idWinding</c>, at least three) and what it blocks
  /// </summary>
  TD3ExitPortal = record
    Areas: array[0..1] of Integer;
    BlockingBits: Integer;
    Points: TArray<TIdVec3>;
  end;

  /// <summary>
  ///   The part of <c>idSoundEmitterLocal</c> that spatialization reads and writes: where the emitter is (in Doom
  ///   units), the loudest range of its channels, and what <c>Spatialize</c> works out
  /// </summary>
  TD3EmitterSpace = record
    /// <summary>origin, in Doom units</summary>
    Origin: TIdVec3;
    /// <summary>maxDistance: the largest maxDistance of the playing channels, in meters</summary>
    MaxDistance: Single;
    /// <summary>realDistance: the straight distance to the listener, in meters</summary>
    RealDistance: Single;
    /// <summary>distance: the distance through the portals, in meters (Doom units while it is searched)</summary>
    Distance: Single;
    /// <summary>spatializedOrigin: where the sound seems to come from, in Doom units</summary>
    SpatializedOrigin: TIdVec3;
    /// <summary>lastValidPortalArea</summary>
    LastValidPortalArea: Integer;
    /// <summary>An emitter at AOrigin (Doom units) with AMaxDistance (meters); every other field is zero and the last valid portal area is -1</summary>
    class function Init(const AOrigin: TIdVec3; AMaxDistance: Single): TD3EmitterSpace; static;
  end;

  /// <summary>Per speaker volumes: left, right, center, sub, rear left, rear right (the first two for stereo)</summary>
  TD3Ears = array[0..5] of Single;

  /// <summary>What <c>AddChannelContribution</c> reads about one playing channel, its sample, its emitter and the listener</summary>
  TD3ChannelInput = record
    /// <summary>parms.soundShaderFlags</summary>
    SoundShaderFlags: Integer;
    /// <summary>parms.volume, in dB</summary>
    VolumeDb: Single;
    /// <summary>parms.minDistance, in meters</summary>
    MinDistance: Single;
    /// <summary>parms.maxDistance, in meters</summary>
    MaxDistance: Single;
    /// <summary>shader->speakerMask: 0 means every speaker</summary>
    SpeakerMask: Integer;
    /// <summary>shader->leadinVolume, in dB (0 = none)</summary>
    LeadinVolumeDb: Single;
    /// <summary>leadinSample->objectInfo.nChannels: 1 or 2</summary>
    SampleChannels: Integer;
    /// <summary>leadinSample->defaultSound</summary>
    SampleIsDefault: Boolean;
    /// <summary>leadinSample->LengthIn44kHzSamples()</summary>
    SampleLength44kHz: Integer;
    /// <summary>the time of the first sample of the block being mixed</summary>
    Current44kHz: Integer;
    /// <summary>chan->trigger44kHzTime</summary>
    Trigger44kHzTime: Integer;
    /// <summary>chan->channelFade.FadeDbAt44kHz(current44kHz)</summary>
    ChannelFadeDb: Single;
    /// <summary>soundClassFade[parms->soundClass].FadeDbAt44kHz(current44kHz)</summary>
    ClassFadeDb: Single;
    SlowmoActive: Boolean;
    SlowmoSpeed: Single;
    /// <summary>chan->disallowSlow</summary>
    DisallowSlow: Boolean;
    /// <summary>sound->origin, in Doom units</summary>
    EmitterOrigin: TIdVec3;
    /// <summary>sound->spatializedOrigin, in Doom units</summary>
    SpatializedOrigin: TIdVec3;
    RealDistance: Single;
    Distance: Single;
    /// <summary>sound->listenerId</summary>
    EmitterListenerId: Integer;
    /// <summary>listenerPrivateId</summary>
    ListenerPrivateId: Integer;
    /// <summary>listenerPos, in meters</summary>
    ListenerPosition: TIdVec3;
    ListenerAxis: TIdMat3;
    /// <summary>2 or 6</summary>
    NumSpeakers: Integer;
  end;

  /// <summary>What the mixing keeps from one block to the next on a channel: <c>lastVolume</c> and <c>lastV</c></summary>
  TD3ChannelState = record
    LastVolume: Single;
    LastV: TD3Ears;
  end;

  /// <summary>The result: whether the channel adds anything, and the volumes to ramp to</summary>
  TD3ChannelGain = record
    Audible: Boolean;
    Volume: Single;
    Ears: TD3Ears;
  end;

implementation

{ TD3SoundCvars }

class function TD3SoundCvars.Defaults: TD3SoundCvars;
begin
  Result.VolumeDb := 0;
  Result.QuadraticFalloff := True;
  Result.UseOcclusion := True;
  Result.DoorDistanceAdd := 150;
  Result.DotBias6 := 0.8;
  Result.MinVolume6 := 0;
  Result.DotBias2 := 1.1;
  Result.MinVolume2 := 0.25;
  Result.SpatializationDecay := 2;
  Result.SubFraction := 0.75;
  Result.GlobalFraction := 0.8;
  Result.ClipVolumes := True;
  Result.PlayDefaultSound := True;
  Result.SlowAttenuate := True;
end;

{ TD3EmitterSpace }

class function TD3EmitterSpace.Init(const AOrigin: TIdVec3; AMaxDistance: Single): TD3EmitterSpace;
begin
  Result := Default(TD3EmitterSpace);
  Result.Origin := AOrigin;
  Result.MaxDistance := AMaxDistance;
  Result.LastValidPortalArea := -1;
end;

end.
