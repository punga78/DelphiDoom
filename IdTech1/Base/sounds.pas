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
//  DESCRIPTION:
//   Created by the sound utility written by Dave Taylor.
//   Kept as a sample, DOOM2  sounds. Frozen.
//
//   The tables S_sfx and S_music are data (sounddata.pas); the numbers of sounds and
//   songs come from the rules of Framework\Audio (TSfxNumberResolver, TMusicNumberResolver),
//   that the composition root gives here
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit sounds;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Audio.Sound.Intf;

//==============================================================================
//
// S_ConfigureSoundNumbers
//
// The rules of the numbers of the sounds (TSfxNumberResolver of Framework\Audio, on the
// table of the game and the aliases of SNDINFO that the ACTORDEF lumps fill), given
// by the composition root; without them S_GetSoundNumForName stops with I_Error
//
//==============================================================================
procedure S_ConfigureSoundNumbers(const AResolver: ISfxNumberResolver);

//==============================================================================
//
// S_ConfigureMusicNumbers
//
// The rules of the numbers of the songs (TMusicNumberResolver of Framework\Audio), given by
// the composition root; without them S_GetMusicNumForName stops with I_Error
//
//==============================================================================
procedure S_ConfigureMusicNumbers(const AResolver: IMusicNumberResolver);

//==============================================================================
//
// S_GetSoundNumForName
//
//==============================================================================
function S_GetSoundNumForName(const ASfxName: string): integer;

//==============================================================================
//
// S_GetSoundNameForNum
//
//==============================================================================
function S_GetSoundNameForNum(const ASfxNumber: integer): string;

//==============================================================================
//
// S_GetRandomSoundList
//
//==============================================================================
function S_GetRandomSoundList(const ASfxNumber: integer): TDNumberList;

//==============================================================================
//
// S_FreeRandomSoundLists
//
//==============================================================================
procedure S_FreeRandomSoundLists;

//==============================================================================
//
// S_FreeMP3Streams
//
//==============================================================================
procedure S_FreeMP3Streams;

//==============================================================================
//
// S_GetMusicNumForName
//
//==============================================================================
function S_GetMusicNumForName(const AMusicName: string): integer;

type
  /// <summary>
  ///   The routines of the sound and music tables, as static methods
  ///   (issue #266): same unit, no virtual call and no interface. The old names stay as one line delegates
  /// </summary>
  TSoundsRoutines = class sealed
  public
    /// <summary>
    ///   Gives the resolver of the sound numbers (ComposeEngine)
    /// </summary>
    class procedure S_ConfigureSoundNumbers(const AResolver: ISfxNumberResolver); static;
    /// <summary>
    ///   Gives the resolver of the music numbers (ComposeEngine)
    /// </summary>
    class procedure S_ConfigureMusicNumbers(const AResolver: IMusicNumberResolver); static;
    /// <summary>
    ///   The number of the sound with the given name
    /// </summary>
    class function S_GetSoundNumForName(const ASfxName: string): integer; static;
    /// <summary>
    ///   The name of the sound with the given number
    /// </summary>
    class function S_GetSoundNameForNum(const ASfxNumber: integer): string; static;
    /// <summary>
    ///   The sounds that may be played for the given one; nil for a sound without name
    /// </summary>
    class function S_GetRandomSoundList(const ASfxNumber: integer): TDNumberList; static;
    /// <summary>
    ///   Frees the random sound lists, each shared list once
    /// </summary>
    class procedure S_FreeRandomSoundLists; static;
    /// <summary>
    ///   Frees the music streams, each shared stream once
    /// </summary>
    class procedure S_FreeMP3Streams; static;
    /// <summary>
    ///   The number of the music with the given name
    /// </summary>
    class function S_GetMusicNumForName(const AMusicName: string): integer; static;
  end;

implementation

uses
  i_system,
  sounddata,
  w_wad,
  DelphiDoom.Audio.SfxRandomGroup;

var
  // given by the composition root (S_ConfigureSoundNumbers)
  sound_numbers: ISfxNumberResolver = nil;
  // given by the composition root (S_ConfigureMusicNumbers)
  music_numbers: IMusicNumberResolver = nil;

procedure S_ConfigureSoundNumbers(const AResolver: ISfxNumberResolver);
begin
  TSoundsRoutines.S_ConfigureSoundNumbers(AResolver);
end;

procedure S_ConfigureMusicNumbers(const AResolver: IMusicNumberResolver);
begin
  TSoundsRoutines.S_ConfigureMusicNumbers(AResolver);
end;

function S_GetSoundNumForName(const ASfxName: string): integer;
begin
  Result := TSoundsRoutines.S_GetSoundNumForName(ASfxName);
end;

function S_GetSoundNameForNum(const ASfxNumber: integer): string;
begin
  Result := TSoundsRoutines.S_GetSoundNameForNum(ASfxNumber);
end;

function S_GetRandomSoundList(const ASfxNumber: integer): TDNumberList;
begin
  Result := TSoundsRoutines.S_GetRandomSoundList(ASfxNumber);
end;

procedure S_FreeRandomSoundLists;
begin
  TSoundsRoutines.S_FreeRandomSoundLists;
end;

procedure S_FreeMP3Streams;
begin
  TSoundsRoutines.S_FreeMP3Streams;
end;

function S_GetMusicNumForName(const AMusicName: string): integer;
begin
  Result := TSoundsRoutines.S_GetMusicNumForName(AMusicName);
end;

//==============================================================================
//
// S_ConfigureSoundNumbers
//
//==============================================================================
class procedure TSoundsRoutines.S_ConfigureSoundNumbers(const AResolver: ISfxNumberResolver);
begin
  sound_numbers := AResolver;
end;

//==============================================================================
//
// S_ConfigureMusicNumbers
//
//==============================================================================
class procedure TSoundsRoutines.S_ConfigureMusicNumbers(const AResolver: IMusicNumberResolver);
begin
  music_numbers := AResolver;
end;

//==============================================================================
//
// S_GetSoundNumForName
//
//==============================================================================
class function TSoundsRoutines.S_GetSoundNumForName(const ASfxName: string): integer;
begin
  if not Assigned(sound_numbers) then
    I_Error('S_GetSoundNumForName(): the sound numbers are not configured (ComposeEngine was not called)');
  result := sound_numbers.NumberForName(ASfxName);
end;

//==============================================================================
//
// S_GetSoundNameForNum
//
//==============================================================================
class function TSoundsRoutines.S_GetSoundNameForNum(const ASfxNumber: integer): string;
begin
  if not Assigned(sound_numbers) then
    I_Error('S_GetSoundNameForNum(): the sound numbers are not configured (ComposeEngine was not called)');
  // JVAL: strupper -> for safety
  result := sound_numbers.NameForNumber(ASfxNumber);
end;

//==============================================================================
// S_GetRandomSoundList
//
// JVAL
// Retrieve the random sound list for a sfx number
// Note
//  Random list is in range of '0'..'9', of the last char of sound name eg
//    dsxxx0
//    dsxxx1
//    dsxxx2
//    dsxxx3
//    dsxxx7
//    dsxxx9
// It is not required to be all the numbers in last char
// Random sound list is saved not only to the sfx_num, but also to other sounds numbers
// of the same 'random' group
// Check WAD for presence of lumps
// The names and lumps of the group are TSfxRandomGroup; the list of numbers is here,
// because it is shared by the records of the table
//
//==============================================================================
class function TSoundsRoutines.S_GetRandomSoundList(const ASfxNumber: integer): TDNumberList;
var
  LSfxName: string;
  LSfxNumber: integer;
  LMembers: TArray<TSfxRandomMember>;
  LIndex: integer;
begin
  LSfxName := S_GetSoundNameForNum(ASfxNumber);
  if LSfxName = '' then
  begin
    result := nil;
    exit;
  end;

  if not Assigned(S_sfx[ASfxNumber].randomsoundlist) then
    S_sfx[ASfxNumber].randomsoundlist := TDNumberList.Create;

  result := S_sfx[ASfxNumber].randomsoundlist;

  if result.Count > 0 then
    exit;

  if not TSfxRandomGroup.IsGroupName(LSfxName) then
  begin
    result.Add(ASfxNumber);  // This sound for sure!
    exit;
  end;

  LMembers := TSfxRandomGroup.Members(LSfxName,
    function(const AName: string): Integer
    begin
      Result := TWadRoutines.W_CheckNumForName(AName);
    end);
  for LIndex := 0 to Length(LMembers) - 1 do
  begin
    LSfxNumber := S_GetSoundNumForName(LMembers[LIndex].Name);
    result.Add(LSfxNumber);
    S_sfx[LSfxNumber].lumpnum := LMembers[LIndex].LumpNumber; // Save the lump number
    if not Assigned(S_sfx[LSfxNumber].randomsoundlist) then
      S_sfx[LSfxNumber].randomsoundlist := result;
  end;
end;

//==============================================================================
//
// S_FreeRandomSoundLists
//
//==============================================================================
class procedure TSoundsRoutines.S_FreeRandomSoundLists;
var
  LIndex, LOther: integer;
  LList: TDNumberList;
begin
  for LIndex := 1 to numsfx - 1 do
  begin
    if Assigned(S_sfx[LIndex].randomsoundlist) then
    begin
      LList := S_sfx[LIndex].randomsoundlist;
      for LOther := LIndex + 1 to numsfx - 1 do
        if S_sfx[LOther].randomsoundlist = LList then
          S_sfx[LIndex].randomsoundlist := nil;
      FreeAndNil(S_sfx[LIndex].randomsoundlist);
    end;
  end;
end;

//==============================================================================
//
// S_FreeMP3Streams
//
//==============================================================================
class procedure TSoundsRoutines.S_FreeMP3Streams;
var
  LIndex, LOther: integer;
  LStream: TDStream;
begin
  for LIndex := 0 to nummusic - 1 do
    if Assigned(S_music[LIndex].mp3stream) then
    begin
      LStream := S_music[LIndex].mp3stream;
      for LOther := LIndex + 1 to nummusic - 1 do
        if S_music[LOther].mp3stream = LStream then
          S_music[LOther].mp3stream := nil;
      FreeAndNil(S_music[LIndex].mp3stream);
    end;
end;

//==============================================================================
//
// S_GetMusicNumForName
//
//==============================================================================
class function TSoundsRoutines.S_GetMusicNumForName(const AMusicName: string): integer;
begin
  if not Assigned(music_numbers) then
    I_Error('S_GetMusicNumForName(): the music numbers are not configured (ComposeEngine was not called)');
  result := music_numbers.NumberForName(AMusicName);
end;

end.
