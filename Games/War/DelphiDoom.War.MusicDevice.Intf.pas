{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - the music: contracts                              }
{                                                                              }
{  Port of wa_playMidi of war_audio.c, war1 (acoto87/war1), (c) 2019 Alejandro  }
{  Coto Gutierrez, zlib License (see Games\War\LICENSE-war1.txt). This is an    }
{  altered version, not the original.                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MusicDevice.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Music.Types;

type
  /// <summary>
  ///   What a synth that is a device (the MIDI of the machine) adds to IWarMusicSynth: it makes no samples, so the player
  ///   cannot scale them for the fade and tells the device the gain, and it cannot start from a clean state by itself
  /// </summary>
  IWarMusicDevice = interface
    ['{5D2B8E14-70A3-4C96-9F1E-B84A63C0D7E5}']
    /// <summary>The gain of the fade, 0 to WAR_MUSIC_GAIN_FULL: told at the start of every block the player mixes</summary>
    procedure SetGain(AGain: Integer);
    /// <summary>A song starts: the controllers of the channels go back to the standard values</summary>
    procedure ResetChannels;
  end;

implementation

end.
