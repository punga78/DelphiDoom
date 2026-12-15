{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 sound world - shared constants and types                 }
{                                                                              }
{  Port of Doom 3 (id Software): the constants of sound\snd_local.h and        }
{  sound\sound.h that the emitters and the world use (SOUND_MAX_CHANNELS,      }
{  SCHANNEL_ANY, PRIMARYFREQ, REMOVE_STATUS_*, SCACHE_SIZE).                   }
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
unit DelphiDoom.D3Sound.Types;

{$I DelphiDoom.D3Sound.inc}

interface

uses
  System.SysUtils;

const
  /// <summary>SOUND_MAX_CHANNELS: the channels of an emitter</summary>
  D3_SOUND_MAX_CHANNELS = 8;
  /// <summary>SCHANNEL_ANY: a sound on no channel of its own</summary>
  D3_SCHANNEL_ANY = 0;
  /// <summary>PRIMARYFREQ: the samples a second of the mixing</summary>
  D3_PRIMARYFREQ = 44100;
  /// <summary>SOUND_MAX_CLASSES: the classes of sounds that fade together</summary>
  D3_SOUND_MAX_CLASSES = 4;
  /// <summary>SCACHE_SIZE: the most bytes of a sample one fetch from the cache gives</summary>
  D3_SCACHE_SIZE = 4096 * 20;
  /// <summary>The 16 ms of a game frame (USERCMD_MSEC), the step of the clock of the null device</summary>
  D3_SOUND_FRAME_MSEC = 16;

  /// <summary>REMOVE_STATUS_ALIVE: the emitter belongs to someone</summary>
  D3_REMOVE_STATUS_ALIVE = 0;
  /// <summary>REMOVE_STATUS_WAITSAMPLEFINISHED: freed, its sounds play to the end first</summary>
  D3_REMOVE_STATUS_WAITSAMPLEFINISHED = 1;
  /// <summary>REMOVE_STATUS_SAMPLEFINISHED: free to be given out again</summary>
  D3_REMOVE_STATUS_SAMPLEFINISHED = 2;

type
  /// <summary>An error of the sound world (a sound class out of range, a mixing buffer of the wrong size)</summary>
  ED3SoundException = class(Exception);

  /// <summary>What the sound world has at a moment, for the summary of a run without a device</summary>
  TD3SoundWorldStatistics = record
    /// <summary>The emitters that belong to an entity or play out their last sounds (slot 0 is never counted)</summary>
    Emitters: Integer;
    /// <summary>The emitters with at least one sound on</summary>
    PlayingEmitters: Integer;
    /// <summary>The channels with a sound on, in all the emitters</summary>
    PlayingChannels: Integer;
  end;

implementation

end.
