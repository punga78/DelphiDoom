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
//  Midi file playback (Legacy)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_midi_legacy;

{$I Doom32.inc}

// The facade of the legacy MIDI player (issue #185): TLegacyMidiPlayer of IdTech1\EngineSystem does the
// work (the play list, the MCI sequencer and the notification window), ComposeEngine gives it
// (I_ConfigureLegacyMidi). i_midi chooses between this player and the internal one.

interface

uses
  DelphiDoom.EngineSystem.Intf;

//==============================================================================
//
// I_ConfigureLegacyMidi
// Gives the unit the legacy MIDI player. The composition root calls it
//
//==============================================================================
procedure I_ConfigureLegacyMidi(const APlayer: ILegacyMidiPlayer);

//==============================================================================
//
// I_PlayMidi_Legacy
//
//==============================================================================
procedure I_PlayMidi_Legacy(AIndex: integer);

//==============================================================================
//
// I_StopMidi_Legacy
//
//==============================================================================
procedure I_StopMidi_Legacy;

//==============================================================================
//
// AddMidiFileToPlayList_Legacy
//
//==============================================================================
procedure AddMidiFileToPlayList_Legacy(const AMidiFile: string);

//==============================================================================
//
// ClearMidiFilePlayList_Legacy
//
//==============================================================================
procedure ClearMidiFilePlayList_Legacy;

//==============================================================================
//
// I_ResumeMidi_Legacy
//
//==============================================================================
procedure I_ResumeMidi_Legacy;

//==============================================================================
//
// I_PauseMidi_Legacy
//
//==============================================================================
procedure I_PauseMidi_Legacy;

//==============================================================================
//
// I_InitMidi_Legacy
//
//==============================================================================
procedure I_InitMidi_Legacy;

//==============================================================================
//
// I_ShutDownMidi_Legacy
//
//==============================================================================
procedure I_ShutDownMidi_Legacy;

//==============================================================================
//
// I_SetMusicVolumeMidi_Legacy
//
//==============================================================================
procedure I_SetMusicVolumeMidi_Legacy(const AVolume: integer);

//==============================================================================
//
// I_ProcessMidi_Legacy
//
//==============================================================================
procedure I_ProcessMidi_Legacy;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TLegacyMidiRoutines = class sealed
  strict private
    class function RequireLegacyPlayer: ILegacyMidiPlayer; static;

  public
    /// <summary>Gives the legacy MIDI player (composition root)</summary>
    class procedure I_ConfigureLegacyMidi(const APlayer: ILegacyMidiPlayer); static;

    /// <summary>Plays the song of the play list with the given index</summary>
    class procedure I_PlayMidi_Legacy(AIndex: integer); static;

    /// <summary>Stops the song</summary>
    class procedure I_StopMidi_Legacy; static;

    /// <summary>Adds a MIDI file to the play list</summary>
    class procedure AddMidiFileToPlayList_Legacy(const AMidiFile: string); static;

    /// <summary>Empties the play list</summary>
    class procedure ClearMidiFilePlayList_Legacy; static;

    /// <summary>Resumes the song</summary>
    class procedure I_ResumeMidi_Legacy; static;

    /// <summary>Pauses the song</summary>
    class procedure I_PauseMidi_Legacy; static;

    /// <summary>Starts the player</summary>
    class procedure I_InitMidi_Legacy; static;

    /// <summary>Stops the player</summary>
    class procedure I_ShutDownMidi_Legacy; static;

    /// <summary>Sets the volume of the music</summary>
    class procedure I_SetMusicVolumeMidi_Legacy(const AVolume: integer); static;

    /// <summary>Feeds the player; called every frame</summary>
    class procedure I_ProcessMidi_Legacy; static;
  end;

implementation

uses
  i_system;

var
  // given by the composition root (I_ConfigureLegacyMidi)
  legacy_player: ILegacyMidiPlayer = nil;

procedure I_ConfigureLegacyMidi(const APlayer: ILegacyMidiPlayer);
begin
  TLegacyMidiRoutines.I_ConfigureLegacyMidi(APlayer);
end;

procedure I_PlayMidi_Legacy(AIndex: integer);
begin
  TLegacyMidiRoutines.I_PlayMidi_Legacy(AIndex);
end;

procedure I_StopMidi_Legacy;
begin
  TLegacyMidiRoutines.I_StopMidi_Legacy;
end;

procedure AddMidiFileToPlayList_Legacy(const AMidiFile: string);
begin
  TLegacyMidiRoutines.AddMidiFileToPlayList_Legacy(AMidiFile);
end;

procedure ClearMidiFilePlayList_Legacy;
begin
  TLegacyMidiRoutines.ClearMidiFilePlayList_Legacy;
end;

procedure I_ResumeMidi_Legacy;
begin
  TLegacyMidiRoutines.I_ResumeMidi_Legacy;
end;

procedure I_PauseMidi_Legacy;
begin
  TLegacyMidiRoutines.I_PauseMidi_Legacy;
end;

procedure I_InitMidi_Legacy;
begin
  TLegacyMidiRoutines.I_InitMidi_Legacy;
end;

procedure I_ShutDownMidi_Legacy;
begin
  TLegacyMidiRoutines.I_ShutDownMidi_Legacy;
end;

procedure I_SetMusicVolumeMidi_Legacy(const AVolume: integer);
begin
  TLegacyMidiRoutines.I_SetMusicVolumeMidi_Legacy(AVolume);
end;

procedure I_ProcessMidi_Legacy;
begin
  TLegacyMidiRoutines.I_ProcessMidi_Legacy;
end;

//==============================================================================
//
// I_ConfigureLegacyMidi
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_ConfigureLegacyMidi(const APlayer: ILegacyMidiPlayer);
begin
  legacy_player := APlayer;
end;

//==============================================================================
//
// RequireLegacyPlayer
//
//==============================================================================
class function TLegacyMidiRoutines.RequireLegacyPlayer: ILegacyMidiPlayer;
begin
  if not Assigned(legacy_player) then
    I_Error('The legacy MIDI player was not configured (ComposeEngine)');
  Result := legacy_player;
end;

//==============================================================================
//
// AddMidiFileToPlayList_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.AddMidiFileToPlayList_Legacy(const AMidiFile: string);
begin
  RequireLegacyPlayer.AddFile(AMidiFile);
end;

//==============================================================================
//
// ClearMidiFilePlayList_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.ClearMidiFilePlayList_Legacy;
begin
  RequireLegacyPlayer.ClearPlayList;
end;

//==============================================================================
//
// I_PlayMidi_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_PlayMidi_Legacy(AIndex: integer);
begin
  RequireLegacyPlayer.Play(AIndex);
end;

//==============================================================================
//
// I_StopMidi_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_StopMidi_Legacy;
begin
  RequireLegacyPlayer.Stop;
end;

//==============================================================================
//
// I_ResumeMidi_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_ResumeMidi_Legacy;
begin
  RequireLegacyPlayer.Resume;
end;

//==============================================================================
//
// I_PauseMidi_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_PauseMidi_Legacy;
begin
  RequireLegacyPlayer.Pause;
end;

//==============================================================================
//
// I_InitMidi_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_InitMidi_Legacy;
begin
  RequireLegacyPlayer.Initialize;
end;

//==============================================================================
//
// I_ShutDownMidi_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_ShutDownMidi_Legacy;
begin
  RequireLegacyPlayer.ShutDown;
end;

//==============================================================================
//
// I_SetMusicVolumeMidi_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_SetMusicVolumeMidi_Legacy(const AVolume: integer);
begin
  RequireLegacyPlayer.SetVolume(AVolume);
end;

//==============================================================================
//
// I_ProcessMidi_Legacy
//
//==============================================================================
class procedure TLegacyMidiRoutines.I_ProcessMidi_Legacy;
begin
  RequireLegacyPlayer.Process;
end;

end.
