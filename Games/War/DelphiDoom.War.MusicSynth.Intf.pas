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
unit DelphiDoom.War.MusicSynth.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.War.Music.Types;

type
  /// <summary>
  ///   What turns the notes into samples: the tsf_* calls of the original. The original uses TinySoundFont and a
  ///   SoundFont whose license is not declared, so no synth is ported here: the engine gets one that is chosen
  ///   later (a test uses a fake that writes down the calls). It renders mono 16 bit at WAR_PLAYBACK_RATE
  /// </summary>
  IWarMusicSynth = interface
    ['{3A6E1D87-B2C4-4F90-A538-9C07D4E1F6B2}']
    /// <summary>tsf_channel_set_presetnumber(channel, program, channel == 9)</summary>
    procedure ProgramChange(AChannel, AProgram: Integer; AIsDrums: Boolean);
    /// <summary>tsf_channel_note_on: AVelocity is velocity / 127 already scaled by the volume of the music</summary>
    procedure NoteOn(AChannel, AKey: Integer; AVelocity: Single);
    /// <summary>Releases the key on the channel.</summary>
    procedure NoteOff(AChannel, AKey: Integer);
    /// <summary>Sets the pitch bend value of the channel.</summary>
    procedure PitchBend(AChannel, AValue: Integer);
    /// <summary>Sets the controller value of the channel.</summary>
    procedure ControlChange(AChannel, AController, AValue: Integer);
    /// <summary>tsf_note_off_all(TRUE): every note stops at once, without a release</summary>
    procedure AllNotesOff;
    /// <summary>tsf_render_short(..., mixing = TRUE): adds ASampleCount samples of the notes that play to ABuffer</summary>
    procedure Render(ABuffer: PSmallInt; ASampleCount: Integer);
  end;

implementation

end.
