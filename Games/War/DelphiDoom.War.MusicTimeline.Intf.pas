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
unit DelphiDoom.War.MusicTimeline.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Music.Types;

type
  /// <summary>
  ///   The events of a song, in order and with the time in whole milliseconds, built on the MIDI stream sequencer
  ///   of Framework\Audio\Midi\Midi (what tml_load gives the original)
  /// </summary>
  IWarMusicTimeline = interface
    ['{C85B2F40-1E93-47A6-8D0C-6A3F57E9B124}']
    /// <summary>Reads a Standard MIDI file; False if it cannot be read (the timeline is empty)</summary>
    function Load(const AMidi: TBytes): Boolean;
    /// <summary>The next event that the original plays; False at the end of the song</summary>
    function TryNext(out AEvent: TWarMusicEvent): Boolean;
    /// <summary>The song goes back to its first event</summary>
    procedure Rewind;
  end;

implementation

end.
