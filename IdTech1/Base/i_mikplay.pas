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
//  MOD, S3M, XM and IT music playback with the tracker written in Pascal
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit i_mikplay;

{$I Doom32.inc}

// The facade of the tracker music (issue #185): TModuleMusicPlayer of IdTech1\EngineSystem does the work,
// ComposeEngine gives it (I_ConfigureMik). The engine calls these routines from TModuleMusicBackend.

interface

uses
  DelphiDoom.EngineSystem.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TMikRoutines = class sealed
  public
    /// <summary>Gives the tracker music player (composition root)</summary>
    class procedure I_ConfigureMik(const APlayer: IModuleMusicPlayer); static;

    /// <summary>Plays the module in the given buffer</summary>
    class procedure I_PlayMik(const AData: pointer; const ASize: integer); static;

    /// <summary>Pauses the module</summary>
    class procedure I_PauseMik; static;

    /// <summary>Resumes the module</summary>
    class procedure I_ResumeMik; static;

    /// <summary>Stops the module</summary>
    class procedure I_StopMik; static;

    /// <summary>Starts the player; I_Error when it was not configured</summary>
    class procedure I_InitMik; static;

    /// <summary>Stops the player</summary>
    class procedure I_ShutDownMik; static;

    /// <summary>Sets the volume of the music</summary>
    class procedure I_SetMusicVolumeMik(AVolume: integer); static;

    /// <summary>Feeds the player; called every frame</summary>
    class procedure I_ProcessMik; static;
  end;

implementation

uses
  i_system;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TMikData = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // given by the composition root (I_ConfigureMik)
      mik_player: IModuleMusicPlayer = nil;
  end;

//==============================================================================
//
// I_ConfigureMik
//
//==============================================================================
class procedure TMikRoutines.I_ConfigureMik(const APlayer: IModuleMusicPlayer);
begin
  TMikData.mik_player := APlayer;
end;

//==============================================================================
//
// I_InitMik
//
//==============================================================================
class procedure TMikRoutines.I_InitMik;
begin
  if not Assigned(TMikData.mik_player) then
    I_Error('I_InitMik(): the tracker music was not configured (ComposeEngine)');
  TMikData.mik_player.Initialize;
end;

//==============================================================================
//
// I_ShutDownMik
//
//==============================================================================
class procedure TMikRoutines.I_ShutDownMik;
begin
  if Assigned(TMikData.mik_player) then
    TMikData.mik_player.ShutDown;
end;

//==============================================================================
//
// I_PlayMik
//
//==============================================================================
class procedure TMikRoutines.I_PlayMik(const AData: pointer; const ASize: integer);
begin
  if Assigned(TMikData.mik_player) then
    TMikData.mik_player.Play(AData, ASize);
end;

//==============================================================================
//
// I_PauseMik
//
//==============================================================================
class procedure TMikRoutines.I_PauseMik;
begin
  if Assigned(TMikData.mik_player) then
    TMikData.mik_player.Pause;
end;

//==============================================================================
//
// I_ResumeMik
//
//==============================================================================
class procedure TMikRoutines.I_ResumeMik;
begin
  if Assigned(TMikData.mik_player) then
    TMikData.mik_player.Resume;
end;

//==============================================================================
//
// I_StopMik
//
//==============================================================================
class procedure TMikRoutines.I_StopMik;
begin
  if Assigned(TMikData.mik_player) then
    TMikData.mik_player.Stop;
end;

//==============================================================================
//
// I_SetMusicVolumeMik
//
//==============================================================================
class procedure TMikRoutines.I_SetMusicVolumeMik(AVolume: integer);
begin
  if Assigned(TMikData.mik_player) then
    TMikData.mik_player.SetVolume(AVolume);
end;

//==============================================================================
//
// I_ProcessMik
//
//==============================================================================
class procedure TMikRoutines.I_ProcessMik;
begin
  if Assigned(TMikData.mik_player) then
    TMikData.mik_player.Process;
end;

end.
