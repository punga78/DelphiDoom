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
//  Support MUSINFO lump (dynamic music changing)
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_levelinfo;

{$I Doom32.inc}

interface

uses
  w_wad;

type
  Plevelinfo_t = ^levelinfo_t;
  // stile-ok: S06 historic record name of the engine
  levelinfo_t = record
    levelname: char8_t;
    musname: char8_t;
    skyflat: char8_t;
    next: Plevelinfo_t;
  end;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TLevelInfoRoutines = class sealed
  public
    /// <summary>The level information of a map, nil when there is none</summary>
    class function P_GetLevelInfo(const ALevelname: string): Plevelinfo_t; static;
    /// <summary>Plays the music that the level information gives to the map</summary>
    class procedure P_LevelInfoChangeMusic; static;
  end;

implementation

uses
  d_delphi,
  g_game,
  p_setup,
  sounddata,
  s_sound,
  z_zone;

type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TLevelInfoData = class sealed
  public
    class var
      levelinfo: Plevelinfo_t;
  end;

//==============================================================================
//
// P_GetLevelInfo
//
//==============================================================================
class function TLevelInfoRoutines.P_GetLevelInfo(const ALevelname: string): Plevelinfo_t;
var
  LCheck: string;
begin
  LCheck := TDelphiRoutines.strupper(ALevelname);
  result := TLevelInfoData.levelinfo;
  while true do
  begin
    if not Assigned(result) then
    begin
      result := TZoneRoutines.Z_Malloc(SizeOf(levelinfo_t), PU_STATIC, nil);
      TDelphiRoutines.ZeroMemory(result, SizeOf(levelinfo_t));
      result.levelname := TWadRoutines.stringtochar8(LCheck);
      result.next := TLevelInfoData.levelinfo;
      TLevelInfoData.levelinfo := result;
    end;
    if TWadRoutines.char8tostring(result.levelname) = LCheck then
      break;
    result := result.next;
  end;
end;

//==============================================================================
//
// P_LevelInfoChangeMusic
//
//==============================================================================
class procedure TLevelInfoRoutines.P_LevelInfoChangeMusic;
var
  LLinfo: Plevelinfo_t;
  LLevelname: string;
  LMusname: string;
  LI: integer;
begin
  LLevelname := TSetupBaseRoutines.P_GetMapName(
{$IFDEF DOOM_OR_HERETIC}TGameSession.GameEpisode,
{$ENDIF}TGameSession.GameMap);
  LLinfo := P_GetLevelInfo(LLevelname);
  LMusname := TDelphiRoutines.strtrim(TDelphiRoutines.strupper(TWadRoutines.char8tostring(LLinfo.musname)));
  if LMusname = '' then
    exit;
  for LI := 0 to TSoundDataState.nummusic - 1 do
    if LMusname = TDelphiRoutines.strupper(S_music[LI].name) then
    begin
      TSoundRoutines.S_ChangeMusic(LI, true);
      exit;
    end;
end;

end.
