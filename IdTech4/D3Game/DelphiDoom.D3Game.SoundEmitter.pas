{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the sound emitter of an entity, without   }
{  audio                                                                       }
{                                                                              }
{  Port of Doom 3 (id Software): the state of sound\snd_emitter.cpp            }
{  (idSoundEmitterLocal::StartSound, StopSound, FadeSound, CurrentlyPlaying)   }
{  that the game can see. Nothing is mixed.                                    }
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
unit DelphiDoom.D3Game.SoundEmitter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Generics.Collections;

type
  /// <summary>A sound that is playing on an emitter</summary>
  TD3SoundChannel = record
    /// <summary>gameSoundChannel_t; 0 is any channel</summary>
    Channel: Integer;
    /// <summary>The name of the shader</summary>
    Shader: AnsiString;
    /// <summary>The SSF_* bits of the shader, the entity and the call together</summary>
    Flags: Integer;
    /// <summary>The level asked by the last fade, in dB (0 with no fade)</summary>
    FadeTo: Single;
    /// <summary>The seconds asked by the last fade</summary>
    FadeTime: Single;
  end;

  /// <summary>
  ///   The sounds of an entity. No sample is read, so the length of a sound is not known: one that loops plays
  ///   until it is stopped, one that does not loop is over as soon as it has started (in the original it is over
  ///   after its length).
  /// </summary>
  TD3SoundEmitter = class // stile-ok: S05 la voce e' il tipo di supporto del solo emettitore
  strict private
    FChannels: TList<TD3SoundChannel>;
    function GetCount: Integer;
    function GetChannel(const AIndex: Integer): TD3SoundChannel;
    procedure RemoveChannel(const AChannel: Integer);
  public
    /// <summary>Nothing playing</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   idSoundEmitterLocal::StartSound: a sound on a channel other than "any" takes the place of the one there;
    ///   a <c>playonce</c> shader that is playing does not start again; there are 8 voices
    /// </summary>
    procedure StartSound(const AShader: AnsiString; const AChannel, AFlags: Integer);
    /// <summary>idSoundEmitterLocal::StopSound; channel 0 stops them all</summary>
    procedure StopSound(const AChannel: Integer);
    /// <summary>idSoundEmitterLocal::FadeSound; channel 0 fades them all</summary>
    procedure FadeSound(const AChannel: Integer; const ATo, AOverSeconds: Single);
    /// <summary>idSoundEmitterLocal::CurrentlyPlaying</summary>
    function CurrentlyPlaying: Boolean;
    /// <summary>The sounds that are playing</summary>
    property Count: Integer read GetCount;
    /// <summary>A sound that is playing, in order of start</summary>
    property Channels[const AIndex: Integer]: TD3SoundChannel read GetChannel; default;
  end;

implementation

uses
  DelphiDoom.Decl.Sound.Types;

const
  // SOUND_MAX_CHANNELS of snd_local.h
  D3_SOUND_MAX_CHANNELS = 8;
  // SCHANNEL_ANY
  D3_ANY_CHANNEL = 0;

constructor TD3SoundEmitter.Create;
begin
  inherited Create;
  FChannels := TList<TD3SoundChannel>.Create;
end;

destructor TD3SoundEmitter.Destroy;
begin
  FChannels.Free;
  inherited Destroy;
end;

function TD3SoundEmitter.GetCount: Integer;
begin
  Result := FChannels.Count;
end;

function TD3SoundEmitter.GetChannel(const AIndex: Integer): TD3SoundChannel;
begin
  Result := FChannels[AIndex];
end;

procedure TD3SoundEmitter.RemoveChannel(const AChannel: Integer);
var
  LIndex: Integer;
begin
  for LIndex := FChannels.Count - 1 downto 0 do
    if (AChannel = D3_ANY_CHANNEL) or (FChannels[LIndex].Channel = AChannel) then
      FChannels.Delete(LIndex);
end;

procedure TD3SoundEmitter.StartSound(const AShader: AnsiString; const AChannel, AFlags: Integer);
var
  LSound: TD3SoundChannel;
begin
  if (AFlags and SSF_PLAY_ONCE) <> 0 then
    for LSound in FChannels do
      if LSound.Shader = AShader then
        Exit;
  if AChannel <> D3_ANY_CHANNEL then
    RemoveChannel(AChannel);
  if ((AFlags and SSF_LOOPING) = 0) or (FChannels.Count >= D3_SOUND_MAX_CHANNELS) then
    Exit;
  LSound := Default(TD3SoundChannel);
  LSound.Channel := AChannel;
  LSound.Shader := AShader;
  LSound.Flags := AFlags;
  FChannels.Add(LSound);
end;

procedure TD3SoundEmitter.StopSound(const AChannel: Integer);
begin
  RemoveChannel(AChannel);
end;

procedure TD3SoundEmitter.FadeSound(const AChannel: Integer; const ATo, AOverSeconds: Single);
var
  LIndex: Integer;
  LSound: TD3SoundChannel;
begin
  for LIndex := 0 to FChannels.Count - 1 do
  begin
    LSound := FChannels[LIndex];
    if (AChannel <> D3_ANY_CHANNEL) and (LSound.Channel <> AChannel) then
      Continue;
    LSound.FadeTo := ATo;
    LSound.FadeTime := AOverSeconds;
    FChannels[LIndex] := LSound;
  end;
end;

function TD3SoundEmitter.CurrentlyPlaying: Boolean;
begin
  Result := FChannels.Count > 0;
end;

end.
