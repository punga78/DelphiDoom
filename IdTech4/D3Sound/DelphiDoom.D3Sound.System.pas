{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - the sound system                           }
{                                                                              }
{  Port of Doom 3 (id Software): the software mixing of idSoundSystemLocal     }
{  (sound\snd_system.cpp: AllocSoundWorld, SetPlayingSoundWorld,               }
{  GetCurrent44kHzTime, AsyncUpdateWrite, SetMute, StopAllSounds of the        }
{  playing world), on a device given by the caller (ID3SoundOutput).           }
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
unit DelphiDoom.D3Sound.System;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils, DelphiDoom.Audio.D3.Types, DelphiDoom.Audio.D3.Intf, DelphiDoom.Audio.D3.ChannelGain,
  DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Intf, DelphiDoom.D3Sound.ShaderSource.Intf,
  DelphiDoom.D3Sound.Clock.Intf, DelphiDoom.D3Sound.Output.Intf, DelphiDoom.D3Sound.World;

type
  /// <summary>
  ///   idSoundSystemLocal with the write API: <c>AsyncUpdateWrite</c> mixes the block of the time it is given
  ///   (4096 samples at 44100 Hz) into the device. The time of the mixing is the start of the last block mixed. The
  ///   system owns the gain (the cvars) and keeps the playing world; it is the clock of its worlds and lets go of them
  ///   when it goes (a world kept by the game then reads the time 0). The device and the shaders are given.
  /// </summary>
  TD3SoundSystem = class(TInterfacedObject, ID3SoundClock)
  strict private
    FOutput: ID3SoundOutput;
    FShaders: ID3SoundShaderSource;
    FGain: TD3ChannelGainCalculator;
    FWorld: TD3SoundWorld;
    FWorldRef: ID3SoundWorld;
    FCurrentSoundTime: Integer;
    FNextWriteBlock: Int64;
    FMuted: Boolean;
    FMixBuffer: TArray<Single>;
    FSamples: TArray<SmallInt>;
    FBlocksMixed: Integer;
    FMissedBlocks: Int64;
    FActiveSounds: Integer;
    FMostActiveSounds: Integer;
    procedure MixBlock(const ABlock: Int64);
  public
    /// <summary>A system on that device, with those cvars and shaders</summary>
    constructor Create(const AOutput: ID3SoundOutput; const ACvars: TD3SoundCvars;
      const AShaders: ID3SoundShaderSource);
    /// <summary>The worlds made by the system let go of it</summary>
    destructor Destroy; override;
    /// <summary>idSoundSystemLocal::AllocSoundWorld: a world on those portals (nil: no render world)</summary>
    function AllocSoundWorld(const APortals: ID3PortalWorld): TD3SoundWorld;
    /// <summary>idSoundSystemLocal::SetPlayingSoundWorld: the world that is mixed (nil: silence)</summary>
    procedure SetPlayingSoundWorld(const AWorld: TD3SoundWorld);
    /// <summary>The world that is mixed, nil if none</summary>
    function GetPlayingSoundWorld: TD3SoundWorld;
    /// <summary>soundSystemLocal.GetCurrent44kHzTime</summary>
    function GetCurrent44kHzTime: Integer;
    /// <summary>
    ///   idSoundSystemLocal::AsyncUpdateWrite: AInTime is in milliseconds; when it reaches the next block, the block
    ///   of that time is mixed and written (the blocks in between are counted as missed, as the original prints them)
    /// </summary>
    procedure AsyncUpdateWrite(const AInTime: Integer);
    /// <summary>
    ///   Mixes and writes the block after the last one (the block 0 when none was written yet), whatever the time:
    ///   for a device that wants to be kept some blocks ahead of what it plays (the position of the buffer of
    ///   idSoundSystemLocal::AsyncUpdate). A later <c>AsyncUpdateWrite</c> of a time before the next block does nothing
    /// </summary>
    procedure WriteNextBlock;
    /// <summary>idSoundSystemLocal::SetMute: the blocks are written silent</summary>
    procedure SetMute(const AMuted: Boolean);
    /// <summary>StopAllSounds of the playing world</summary>
    procedure StopAllSounds;
    /// <summary>The cvars of the mixing</summary>
    function Cvars: TD3SoundCvars;
    /// <summary>The blocks mixed since the start</summary>
    property BlocksMixed: Integer read FBlocksMixed;
    /// <summary>The blocks that were skipped because the time jumped beyond them</summary>
    property MissedBlocks: Int64 read FMissedBlocks;
    /// <summary>soundStats.activeSounds: the channels that added something to the last block</summary>
    property ActiveSounds: Integer read FActiveSounds;
    /// <summary>The most channels that added something to one block</summary>
    property MostActiveSounds: Integer read FMostActiveSounds;
  end;

implementation

uses
  DelphiDoom.Audio.D3.SpeakerMixer;

const
  // MIXBUFFER_SAMPLES
  D3_MIX_BLOCK = 4096;
  // nextWriteBlock = 0xffffffff: no block written yet
  D3_NO_BLOCK = -1;

{ TD3SoundSystem }

constructor TD3SoundSystem.Create(const AOutput: ID3SoundOutput; const ACvars: TD3SoundCvars;
  const AShaders: ID3SoundShaderSource);
begin
  inherited Create;
  FOutput := AOutput;
  FShaders := AShaders;
  FGain := TD3ChannelGainCalculator.Create(ACvars);
  FNextWriteBlock := D3_NO_BLOCK;
  SetLength(FMixBuffer, D3_MIX_BLOCK * 6);
  SetLength(FSamples, D3_MIX_BLOCK * 6);
end;

destructor TD3SoundSystem.Destroy;
begin
  SetPlayingSoundWorld(nil);
  FGain.Free;
  inherited Destroy;
end;

function TD3SoundSystem.AllocSoundWorld(const APortals: ID3PortalWorld): TD3SoundWorld;
begin
  Result := TD3SoundWorld.Create(Self, FGain, FShaders, APortals);
end;

procedure TD3SoundSystem.SetPlayingSoundWorld(const AWorld: TD3SoundWorld);
begin
  if Assigned(FWorld) and (FWorld <> AWorld) then
    FWorld.DetachSystem;
  FWorld := AWorld;
  FWorldRef := AWorld;
end;

function TD3SoundSystem.GetPlayingSoundWorld: TD3SoundWorld;
begin
  Result := FWorld;
end;

function TD3SoundSystem.GetCurrent44kHzTime: Integer;
begin
  Result := FCurrentSoundTime;
end;

function TD3SoundSystem.Cvars: TD3SoundCvars;
begin
  Result := FGain.Cvars;
end;

procedure TD3SoundSystem.SetMute(const AMuted: Boolean);
begin
  FMuted := AMuted;
end;

procedure TD3SoundSystem.StopAllSounds;
begin
  if Assigned(FWorld) then
    FWorld.StopAllSounds;
end;

procedure TD3SoundSystem.AsyncUpdateWrite(const AInTime: Integer);
var
  LBlockTime: Single;
  LBlock: Int64;
begin
  if not Assigned(FOutput) then
    Exit;
  // ( inTime * 44.1f / MIXBUFFER_SAMPLES ), one float operation at a time
  LBlockTime := AInTime;
  LBlockTime := LBlockTime * 44.1;
  LBlockTime := LBlockTime / D3_MIX_BLOCK;
  LBlock := Trunc(LBlockTime);
  if FNextWriteBlock = D3_NO_BLOCK then
    FNextWriteBlock := LBlock;
  if LBlock < FNextWriteBlock then
    Exit;
  if LBlock <> FNextWriteBlock then
    Inc(FMissedBlocks, LBlock - FNextWriteBlock);
  MixBlock(LBlock);
end;

procedure TD3SoundSystem.WriteNextBlock;
begin
  if not Assigned(FOutput) then
    Exit;
  if FNextWriteBlock = D3_NO_BLOCK then
    MixBlock(0)
  else
    MixBlock(FNextWriteBlock);
end;

procedure TD3SoundSystem.MixBlock(const ABlock: Int64);
var
  LSampleTime: Integer;
  LNumSpeakers: Integer;
begin
  LSampleTime := Integer(ABlock * D3_MIX_BLOCK);
  LNumSpeakers := FOutput.GetNumberOfSpeakers;
  // clear the buffer for all the mixing output
  FillChar(FMixBuffer[0], D3_MIX_BLOCK * LNumSpeakers * SizeOf(Single), 0);
  FActiveSounds := 0;
  // let the active sound world mix all the channels in unless muted
  if not FMuted and Assigned(FWorld) then
    FActiveSounds := FWorld.MixLoop(LSampleTime, LNumSpeakers, @FMixBuffer[0]);
  if FActiveSounds > FMostActiveSounds then
    FMostActiveSounds := FActiveSounds;
  TD3SpeakerMixer.ToSamples(@FSamples[0], @FMixBuffer[0], D3_MIX_BLOCK * LNumSpeakers);
  FOutput.Write(@FSamples[0], D3_MIX_BLOCK * LNumSpeakers);
  // only move to the next block if the write was successful
  FNextWriteBlock := ABlock + 1;
  FCurrentSoundTime := LSampleTime;
  Inc(FBlocksMixed);
end;

end.
