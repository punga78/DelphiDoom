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
//  Speed Haste: the race in a saved game. The saved game of the engine and
//  p_saveg do not change: the state of the race goes in a file beside each
//  one, <saved game>.speed (TRacingSaveGameCodec of Games\Racing).
//  G_ConfigureSaveGameExtension (g_game) calls SH_SaveGame after the engine has
//  written its file and SH_LoadGame after it has read its own and built the
//  level again.
//
//------------------------------------------------------------------------------

unit speed_saveg;

{$I Doom32.inc}

interface

//==============================================================================
//
// SH_SaveGame
//
//==============================================================================
procedure SH_SaveGame(const AFileName: string);

//==============================================================================
//
// SH_LoadGame
//
//==============================================================================
procedure SH_LoadGame(const AFileName: string);

//==============================================================================
//
// SH_ScriptSaveGame, SH_ScriptLoadGame
// The steps "save" and "load" of a script of commands (-autoscript)
//
//==============================================================================
procedure SH_ScriptSaveGame(ASlot: integer);

procedure SH_ScriptLoadGame(ASlot: integer);

type
  /// <summary>
  ///   The routines of this unit as static methods (issue #266): same unit, no virtual call and no interface.
  ///   The old names stay in the interface as one line delegates
  /// </summary>
  TSpeedSaveGameRoutines = class sealed
  public
    /// <summary>Writes the state of the race beside the saved game</summary>
    class procedure SH_SaveGame(const AFileName: string); static;
    /// <summary>Reads the state of the race beside the saved game</summary>
    class procedure SH_LoadGame(const AFileName: string); static;
    /// <summary>The step "save" of a script of commands</summary>
    class procedure SH_ScriptSaveGame(ASlot: integer); static;
    /// <summary>The step "load" of a script of commands</summary>
    class procedure SH_ScriptLoadGame(ASlot: integer); static;
  end;

implementation

uses
  SysUtils,
  Classes,
  g_game,
  speed_race,
  DelphiDoom.Racing.RaceController,
  DelphiDoom.Racing.SaveGameCodec;

const
  SIDE_FILE_EXTENSION = '.speed';

procedure SH_SaveGame(const AFileName: string);
begin
  TSpeedSaveGameRoutines.SH_SaveGame(AFileName);
end;

procedure SH_LoadGame(const AFileName: string);
begin
  TSpeedSaveGameRoutines.SH_LoadGame(AFileName);
end;

procedure SH_ScriptSaveGame(ASlot: integer);
begin
  TSpeedSaveGameRoutines.SH_ScriptSaveGame(ASlot);
end;

procedure SH_ScriptLoadGame(ASlot: integer);
begin
  TSpeedSaveGameRoutines.SH_ScriptLoadGame(ASlot);
end;

//==============================================================================
//
// SH_SaveGame
//
//==============================================================================
class procedure TSpeedSaveGameRoutines.SH_SaveGame(const AFileName: string);
var
  LRace: TRacingRaceController;
  LBytes: TBytes;
  LStream: TFileStream;
begin
  LRace := TSpeedRaceRoutines.SH_Race;
  if not Assigned(LRace) then
    exit;
  LBytes := TRacingSaveGameCodec.Encode(LRace, TSpeedRaceRoutines.SH_Random);
  LStream := TFileStream.Create(AFileName + SIDE_FILE_EXTENSION, fmCreate);
  try
    LStream.WriteBuffer(LBytes[0], Length(LBytes));
  finally
    LStream.Free;
  end;
end;

//==============================================================================
//
// SH_LoadGame
//
//==============================================================================
class procedure TSpeedSaveGameRoutines.SH_LoadGame(const AFileName: string);
var
  LRace: TRacingRaceController;
  LBytes: TBytes;
  LStream: TFileStream;
  LName: string;
begin
  LRace := TSpeedRaceRoutines.SH_Race;
  if not Assigned(LRace) then
    exit;
  LName := AFileName + SIDE_FILE_EXTENSION;
  // the objects of the saved game are the ones of the race now: the cars take them again, and the
  // thinker that the engine freed with the others goes back to the head of the list
  TSpeedRaceRoutines.SH_RebindCars;
  TSpeedRaceRoutines.SH_AddRaceThinker;
  if not FileExists(LName) then
  begin
    TSpeedRaceRoutines.SH_RaceLog('Speed Haste: the saved game has no state of the race (' + LName + '): the race starts again');
    exit;
  end;
  LStream := TFileStream.Create(LName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(LBytes, LStream.Size);
    if Length(LBytes) > 0 then
      LStream.ReadBuffer(LBytes[0], Length(LBytes));
  finally
    LStream.Free;
  end;
  if not TRacingSaveGameCodec.Decode(LRace, LBytes, TSpeedRaceRoutines.SH_Random) then
    TSpeedRaceRoutines.SH_RaceLog('Speed Haste: the state of the race in ' + LName + ' is not of this level: the race starts again');
end;

//==============================================================================
//
// SH_ScriptSaveGame
//
//==============================================================================
class procedure TSpeedSaveGameRoutines.SH_ScriptSaveGame(ASlot: integer);
begin
  TGameRoutines.G_SaveGame(ASlot, 'AUTOSCRIPT');
end;

//==============================================================================
//
// SH_ScriptLoadGame
//
//==============================================================================
class procedure TSpeedSaveGameRoutines.SH_ScriptLoadGame(ASlot: integer);
begin
  TGameRoutines.G_LoadGame(IntToStr(ASlot));
end;

end.
