//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Midi file playback
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_midi;

{$I Doom32.inc}

interface

uses
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.Engine.Midi.Intf;

const
  MThd = $6468544D; // Start of file
  MTrk = $6B72544D; // Start of track

const
  midivolumecontrol: array[0..15] of integer = (
    0, 7, 13, 20, 27, 33, 40, 47, 53, 60, 67, 73, 80, 87, 93, 100
  );

const
  MIDI_CTRLCHANGE: Byte = $B0; // + ctrlr + value
  MIDICTRL_VOLUME: Byte = $07;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TMidiRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      snd_uselegacymidiplayer: integer = 2;
  strict private
    class function ConfiguredMidiPlayer: IEngineMidiSongPlayer; static;

  public
    /// <summary>Plays a MIDI file with the chosen player</summary>
    class procedure I_PlayMidi(const AMidiFile: string); static;

    /// <summary>Stops the song</summary>
    class procedure I_StopMidi; static;

    /// <summary>Resumes the song</summary>
    class procedure I_ResumeMidi; static;

    /// <summary>Pauses the song</summary>
    class procedure I_PauseMidi; static;

    /// <summary>Chooses the player from the command line and starts it</summary>
    class procedure I_InitMidi; static;

    /// <summary>Stops the player</summary>
    class procedure I_ShutDownMidi; static;

    /// <summary>Sets the volume of the music</summary>
    class procedure I_SetMusicVolumeMidi(AVolume: integer); static;

    /// <summary>Feeds the player; called every frame</summary>
    class procedure I_ProcessMidi; static;

    /// <summary>The midi device of -mididevice, or the midi mapper</summary>
    class function I_SelectDefaultMidiDevice: Cardinal; static;

    /// <summary>Gives the player of the midi stream (composition root)</summary>
    class procedure I_ConfigureMidi(const APlayer: IEngineMidiSongPlayer); static;

    /// <summary>Gives the command line that chooses the player and the device (composition root)</summary>
    class procedure I_ConfigureMidiOptions(const ACommandLine: ICommandLine); static;
  end;

implementation

uses
  Windows,
  Messages,
  MMSystem,
  d_delphi,
  i_system,
  i_midi_legacy,
  DelphiDoom.EngineSystem.MidiPlayerSelection;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TMidiData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      midiplayer: IEngineMidiSongPlayer = nil;
      // given by the composition root (I_ConfigureMidiOptions)
      midi_commandline: ICommandLine = nil;
    class var
      uselegacymidiplayer: boolean;
  end;

//==============================================================================
//
// I_ConfigureMidiOptions
//
//==============================================================================
class procedure TMidiRoutines.I_ConfigureMidiOptions(const ACommandLine: ICommandLine);
begin
  TMidiData.midi_commandline := ACommandLine;
end;

//==============================================================================
//
// I_ConfigureMidi
//
//==============================================================================
class procedure TMidiRoutines.I_ConfigureMidi(const APlayer: IEngineMidiSongPlayer);
begin
  TMidiData.midiplayer := APlayer;
end;

//==============================================================================
//
// ConfiguredMidiPlayer
//
//==============================================================================
class function TMidiRoutines.ConfiguredMidiPlayer: IEngineMidiSongPlayer;
begin
  if not Assigned(TMidiData.midiplayer) then
    I_Error('I_PlayMidi(): the MIDI player is not configured (ComposeEngine)');
  Result := TMidiData.midiplayer;
end;

//==============================================================================
//
// I_PlayMidi
//
//==============================================================================
class procedure TMidiRoutines.I_PlayMidi(const AMidiFile: string);
begin
  if TMidiData.uselegacymidiplayer then
  begin
    TLegacyMidiRoutines.ClearMidiFilePlayList_Legacy;
    TLegacyMidiRoutines.AddMidiFileToPlayList_Legacy(AMidiFile);
    TLegacyMidiRoutines.I_PlayMidi_Legacy(0);
  end
  else
    ConfiguredMidiPlayer.Play(AMidiFile);
end;

//==============================================================================
//
// I_StopMidi
//
//==============================================================================
class procedure TMidiRoutines.I_StopMidi;
begin
  if TMidiData.uselegacymidiplayer then
    TLegacyMidiRoutines.I_StopMidi_Legacy
  else
  begin
    if Assigned(TMidiData.midiplayer) then
      TMidiData.midiplayer.Stop;
  end;
end;

//==============================================================================
//
// I_ResumeMidi
//
//==============================================================================
class procedure TMidiRoutines.I_ResumeMidi;
begin
  if TMidiData.uselegacymidiplayer then
    TLegacyMidiRoutines.I_ResumeMidi_Legacy
  else
  begin
    if Assigned(TMidiData.midiplayer) then
      TMidiData.midiplayer.Resume;
  end;
end;

//==============================================================================
//
// I_PauseMidi
//
//==============================================================================
class procedure TMidiRoutines.I_PauseMidi;
begin
  if TMidiData.uselegacymidiplayer then
    TLegacyMidiRoutines.I_PauseMidi_Legacy
  else
  begin
    if Assigned(TMidiData.midiplayer) then
      TMidiData.midiplayer.Pause;
  end;
end;

//==============================================================================
//
// I_InitMidi
//
//==============================================================================
class procedure TMidiRoutines.I_InitMidi;
begin
  if Assigned(TMidiData.midi_commandline) then
    snd_uselegacymidiplayer := TMidiPlayerSelection.ResolvePlayer(TMidiData.midi_commandline, snd_uselegacymidiplayer);
  TMidiData.uselegacymidiplayer := TMidiPlayerSelection.IsLegacy(snd_uselegacymidiplayer);
  if TMidiData.uselegacymidiplayer then
  begin
    TDelphiRoutines.printf('Using legacy midi playback'#13#10);
    TLegacyMidiRoutines.I_InitMidi_Legacy;
  end
  else
  begin
    if Assigned(TMidiData.midiplayer) then
      TMidiData.midiplayer.Initialize;
  end;
end;

//==============================================================================
//
// I_ShutDownMidi
//
//==============================================================================
class procedure TMidiRoutines.I_ShutDownMidi;
begin
  if TMidiData.uselegacymidiplayer then
    TLegacyMidiRoutines.I_ShutDownMidi_Legacy
  else
  begin
    if Assigned(TMidiData.midiplayer) then
      TMidiData.midiplayer.ShutDown;
  end;
end;

//==============================================================================
//
// I_SetMusicVolumeMidi
//
//==============================================================================
class procedure TMidiRoutines.I_SetMusicVolumeMidi(AVolume: integer);
begin
  if TMidiData.uselegacymidiplayer then
    TLegacyMidiRoutines.I_SetMusicVolumeMidi_Legacy(AVolume)
  else
  begin
    if Assigned(TMidiData.midiplayer) then
      TMidiData.midiplayer.SetVolume(AVolume);
  end;
end;

//==============================================================================
//
// I_ProcessMidi
//
//==============================================================================
class procedure TMidiRoutines.I_ProcessMidi;
begin
  if TMidiData.uselegacymidiplayer then
    TLegacyMidiRoutines.I_ProcessMidi_Legacy
  else
  begin
    if Assigned(TMidiData.midiplayer) then
      TMidiData.midiplayer.Process;
  end;
end;

//==============================================================================
//
// I_SelectDefaultMidiDevice
//
//==============================================================================
class function TMidiRoutines.I_SelectDefaultMidiDevice: Cardinal;
begin
  Result := MIDI_MAPPER;
  if Assigned(TMidiData.midi_commandline) then
    Result := TMidiPlayerSelection.ResolveDevice(TMidiData.midi_commandline, MIDI_MAPPER);
end;

end.
