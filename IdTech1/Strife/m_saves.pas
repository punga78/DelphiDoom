//------------------------------------------------------------------------------
//
//  DelphiStrife is a source port of the game Strife.
//
//  Based on:
//    - Linux Doom by "id Software"
//    - Chocolate Strife by "Simon Howard"
//    - DelphiDoom by "Jim Valavanis"
//
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2005 Simon Howard
//  Copyright (C) 2010 James Haley, Samuel Villarreal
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
// Strife Hub Saving Code
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit m_saves;

{$I Doom32.inc}

interface

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSaveSlotRoutines = class sealed
  public
    class var
      //
      // File Paths
      //
      // Strife maintains multiple file paths related to savegames.
      //
      savepath: string;     // The actual path of the selected saveslot
      savepathtemp: string; // The path of the temporary saveslot (strfsav6.ssg)
      loadpath: string;     // Path used while loading the game

      character_name: string; // Name of "character" for saveslot
  public
    //==============================================================================
    //
    // M_SafeFilePath
    //
    //==============================================================================
    /// <summary>
    ///   Joins a base path and a component with a backslash and normalizes repeated slashes, using the current
    ///   directory when the base is empty.
    /// </summary>
    class function M_SafeFilePath(ABasepath: string; const ANewcomponent: string): string; static; // stile-ok: S10 ABasepath is changed by the routine

    //==============================================================================
    //
    // M_MakeStrifeSaveDir
    //
    //==============================================================================
    /// <summary>
    ///   Builds the name of the save slot directory (strfsav followed by the slot number and .ssg plus an optional
    ///   suffix).
    /// </summary>
    class function M_MakeStrifeSaveDir(const ASlotnum: integer; const AExtra: string): string; static;

    //==============================================================================
    //
    // M_ToCurr
    //
    //==============================================================================
    /// <summary>
    ///   Copies all files of the save slot directory into the temporary current-game directory after clearing it.
    /// </summary>
    class procedure M_ToCurr; static;

    //==============================================================================
    //
    // M_FromCurr
    //
    //==============================================================================
    /// <summary>Copies all files of the temporary current-game directory back into the save slot directory.</summary>
    class procedure M_FromCurr; static;

    //==============================================================================
    //
    // M_ClearSlot
    //
    //==============================================================================
    /// <summary>
    ///   Deletes all files in the current save slot directory; stops with an error if the path is not set or the
    ///   directory cannot be read.
    /// </summary>
    class procedure M_ClearSlot; static;

    //==============================================================================
    //
    // M_ClearTmp
    //
    //==============================================================================
    /// <summary>
    ///   Deletes all files in the temporary current-game directory; stops with an error if the path is not set or the
    ///   directory cannot be read.
    /// </summary>
    class procedure M_ClearTmp; static;

    //==============================================================================
    //
    // M_SaveMoveHereToMap
    //
    //==============================================================================
    /// <summary>Renames the temporary 'here' map save to the file named after the current map number.</summary>
    class procedure M_SaveMoveHereToMap; static;

    //==============================================================================
    //
    // M_ReadMisObj
    //
    //==============================================================================
    /// <summary>
    ///   Loads the mission objective text from the temporary directory into the dialog state, warning if the file is
    ///   empty.
    /// </summary>
    class procedure M_ReadMisObj; static;

    //==============================================================================
    //
    // M_ReadWorldVars
    //
    //==============================================================================
    /// <summary>Reads the world variables of the saved game from the temporary directory.</summary>
    class procedure M_ReadWorldVars; static;

    //==============================================================================
    //
    // M_SaveMoveMapToHere
    //
    //==============================================================================
    /// <summary>Renames the save file of the current map in the slot directory to 'here'.</summary>
    class procedure M_SaveMoveMapToHere; static;

    //==============================================================================
    //
    // M_SaveMisObj
    //
    //==============================================================================
    /// <summary>Writes the current mission objective text to the mis_obj file in the given directory.</summary>
    class procedure M_SaveMisObj(const APath: string); static;

    //==============================================================================
    //
    // M_SaveWorldVars
    //
    //==============================================================================
    /// <summary>Writes the world variables to the world_vars file in the given directory.</summary>
    class procedure M_SaveWorldVars(const APath: string); static;

    //==============================================================================
    //
    // M_SaveSaveScreenShot
    //
    //==============================================================================
    /// <summary>Writes the save game thumbnail (sshot file) into the given directory.</summary>
    class procedure M_SaveSaveScreenShot(const APath: string); static;

    //==============================================================================
    //
    // M_CreateSaveDirs
    //
    //==============================================================================
    /// <summary>
    ///   Creates the nine save slot directories under the given save directory, warning for each one that cannot be
    ///   created.
    /// </summary>
    class procedure M_CreateSaveDirs(const ASavedir: string); static;

    //==============================================================================
    //
    // M_ClearSlotNum
    //
    //==============================================================================
    /// <summary>
    ///   Deletes all files in the directory of the given save slot number; stops with an error if the directory cannot
    ///   be read.
    /// </summary>
    class procedure M_ClearSlotNum(const ANum: integer); static;
  end;


implementation

uses
  d_delphi,
  i_system,
  p_dialog,
  p_saveg,
  m_argv,
  g_game;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TSaveSlotLocalRoutines = class sealed
  public
    class function M_NormalizeSlashes(const AStr: string): string; static;
  end;

//==============================================================================
//
// M_ClearSlotNum
//
//==============================================================================
class procedure TSaveSlotRoutines.M_ClearSlotNum(const ANum: integer);
var
  LFiles: TDSTringList;
  LFilepath: string;
  LI: integer;
  LPath: string;
begin
  LPath := M_SafeFilePath(TArgvRoutines.M_SaveFileName(''), M_MakeStrifeSaveDir(ANum, ''));
  if LPath = '' then
    I_Error('M_ClearSlotNum(): you fucked up savedir man!');

  LFiles := TDelphiRoutines.findfiles(LPath + '\*');
  if (not Assigned(LFiles)) or (LFiles.Count = 0) then
    I_Error('M_ClearTmp(): Couldn''t open dir %s', [LPath]);

  for LI := 0 to LFiles.Count - 1 do
  begin
    if (LFiles.Strings[LI] = '.') or (LFiles.Strings[LI] = '..') then
      continue;

    // haleyjd: use M_SafeFilePath, not sprintf
    LFilepath := M_SafeFilePath(LPath, LFiles.Strings[LI]);
    TDelphiRoutines.fdelete(LFilepath);
  end;
  LFiles.Free;
end;

//==============================================================================
// M_ClearTmp
//
// ClearTmp
//
// Clear the temporary save directory
//
//==============================================================================
class procedure TSaveSlotRoutines.M_ClearTmp;
var
  LFiles: TDSTringList;
  LFilepath: string;
  LI: integer;
begin
  if savepathtemp = '' then
    I_Error('M_ClearTmp(): you fucked up savedir man!');

  LFiles := TDelphiRoutines.findfiles(savepathtemp + '\*');
  if (not Assigned(LFiles)) or (LFiles.Count = 0) then
    I_Error('M_ClearTmp(): Couldn''t open dir %s', [savepathtemp]);

  for LI := 0 to LFiles.Count - 1 do
  begin
    if (LFiles.Strings[LI] = '.') or (LFiles.Strings[LI] = '..') then
      continue;

    // haleyjd: use M_SafeFilePath, not sprintf
    LFilepath := M_SafeFilePath(savepathtemp, LFiles.Strings[LI]);
    TDelphiRoutines.fdelete(LFilepath);
  end;
  LFiles.Free;
end;

//==============================================================================
// M_ClearSlot
//
// ClearSlot
//
// Clear a single save slot folder
//
//==============================================================================
class procedure TSaveSlotRoutines.M_ClearSlot;
var
  LFiles: TDSTringList;
  LFilepath: string;
  LI: integer;
begin
  if savepath = '' then
    I_Error('userdir is fucked up man!');

  LFiles := TDelphiRoutines.findfiles(savepath + '\*');
  if (not Assigned(LFiles)) or (LFiles.Count = 0) then
    I_Error('M_ClearSlot(): Couldn''t open dir %s', [savepath]);

  for LI := 0 to LFiles.Count - 1 do
  begin
    if (LFiles.Strings[LI] = '.') or (LFiles.Strings[LI] = '..') then
      continue;

    // haleyjd: use M_SafeFilePath, not sprintf
    LFilepath := M_SafeFilePath(savepath, LFiles.Strings[LI]);
    TDelphiRoutines.fdelete(LFilepath);
  end;
  LFiles.Free;
end;

//==============================================================================
// M_FromCurr
//
// FromCurr
//
// Copying files from savepathtemp to savepath
//
//==============================================================================
class procedure TSaveSlotRoutines.M_FromCurr;
var
  LFiles: TDSTringList;
  LSrcfilename: string;
  LDstfilename: string;
  LI: integer;
begin
  LFiles := TDelphiRoutines.findfiles(savepathtemp + '\*');
  if (not Assigned(LFiles)) or (LFiles.Count = 0) then
    I_Error('ClearSlot(): Couldn''t open dir %s', [savepathtemp]);

  for LI := 0 to LFiles.Count - 1 do
  begin
    if (LFiles.Strings[LI] = '.') or (LFiles.Strings[LI] = '..') then
      continue;

    // haleyjd: use M_SafeFilePath, not sprintf
    LSrcfilename := M_SafeFilePath(savepathtemp, LFiles.Strings[LI]);
    LDstfilename := M_SafeFilePath(savepath, LFiles.Strings[LI]);
    TDelphiRoutines.CopyFile2(LSrcfilename, LDstfilename);
  end;
  LFiles.Free;
end;

//==============================================================================
// M_ToCurr
//
// ToCurr
//
// Copying files from savepath to savepathtemp
//
//==============================================================================
class procedure TSaveSlotRoutines.M_ToCurr;
var
  LFiles: TDSTringList;
  LSrcfilename: string;
  LDstfilename: string;
  LI: integer;
begin
  M_ClearTmp;
  LFiles := TDelphiRoutines.findfiles(savepath + '\*');
  if (not Assigned(LFiles)) or (LFiles.Count = 0) then
    I_Error('ToCurr(): Couldn''t open dir %s', [savepath]);

  for LI := 0 to LFiles.Count - 1 do
  begin
    if (LFiles.Strings[LI] = '.') or (LFiles.Strings[LI] = '..') then
      continue;

    // haleyjd: use M_SafeFilePath, not sprintf
    LSrcfilename := M_SafeFilePath(savepath,     LFiles.Strings[LI]);
    LDstfilename := M_SafeFilePath(savepathtemp, LFiles.Strings[LI]);
    TDelphiRoutines.CopyFile2(LSrcfilename, LDstfilename);
  end;
  LFiles.Free;
end;

//==============================================================================
//
// M_SaveMoveMapToHere
//
// Moves a map to the "HERE" save.
//
//==============================================================================
class procedure TSaveSlotRoutines.M_SaveMoveMapToHere;
var
 LMapsave: string;
 LHeresave: string;
begin
  // haleyjd: use M_SafeFilePath, not sprintf
  LMapsave := M_SafeFilePath(savepath, TDelphiRoutines.itoa(TGameSession.GameMap));
  LHeresave := M_SafeFilePath(savepath, 'here');

  TDelphiRoutines.frename(LMapsave, LHeresave);
end;

//==============================================================================
//
// M_SaveMoveHereToMap
//
// Moves the "HERE" save to a map.
//
//==============================================================================
class procedure TSaveSlotRoutines.M_SaveMoveHereToMap;
var
 LMapsave: string;
 LHeresave: string;
begin
  // haleyjd: use M_SafeFilePath, not sprintf
  LMapsave := M_SafeFilePath(savepathtemp, TDelphiRoutines.itoa(TGameSession.GameMap));
  LHeresave := M_SafeFilePath(savepathtemp, 'here');

  TDelphiRoutines.frename(LMapsave, LHeresave);
end;

//==============================================================================
//
// M_SaveMisObj
//
// Writes the mission objective into the MIS_OBJ file.
//
//==============================================================================
class procedure TSaveSlotRoutines.M_SaveMisObj(const APath: string);
var
 LDestpath: string;
 LL: TDStringList;
begin
  // haleyjd 20110210: use M_SafeFilePath, not sprintf
  LDestpath := M_SafeFilePath(APath, 'mis_obj');
  LL := TDStringList.Create;
  LL.Text := TDialogRoutines.mission_objective;
  LL.SaveToFile(LDestpath);
  LL.Free;
end;

//==============================================================================
//
// M_SaveWorldVars
//
//==============================================================================
class procedure TSaveSlotRoutines.M_SaveWorldVars(const APath: string);
begin
  TSaveGameRoutines.P_ArchiveWorldVariables(M_SafeFilePath(APath, 'world_vars'));
end;

//==============================================================================
//
// M_SaveSaveScreenShot
//
//==============================================================================
class procedure TSaveSlotRoutines.M_SaveSaveScreenShot(const APath: string);
begin
  TSaveGameRoutines.P_ArchiveScreenShot(M_SafeFilePath(APath, 'sshot'));
end;

//==============================================================================
//
// M_ReadMisObj
//
// Reads the mission objective from the MIS_OBJ file.
//
//==============================================================================
class procedure TSaveSlotRoutines.M_ReadMisObj;
var
  LSrcpath: string;
  LL: TDStringList;
begin
  // haleyjd: use M_SafeFilePath, not sprintf
  LSrcpath := M_SafeFilePath(savepathtemp, 'mis_obj');
  LL := TDStringList.Create;
  LL.LoadFromFile(LSrcpath);
  if LL.Count = 0 then
    I_Warning('M_ReadMisObj(): Can not load mission objective'#13#10);
  TDialogRoutines.mission_objective := LL.Text;
  LL.Free;
end;

//==============================================================================
//
// M_ReadWorldVars
//
//==============================================================================
class procedure TSaveSlotRoutines.M_ReadWorldVars;
begin
  TSaveGameRoutines.P_UnarchiveWorldVariables(M_SafeFilePath(savepathtemp, 'world_vars'));
end;

//==============================================================================
//
// M_NormalizeSlashes
//
// Remove trailing slashes, translate backslashes to slashes
// The string to normalize is passed and returned in str
//
// killough 11/98: rewritten
//
// [STRIFE] - haleyjd 20110210: Borrowed from Eternity and adapted to respect
// the DIR_SEPARATOR define used by Choco Doom. This routine originated in
// BOOM.
//
//==============================================================================
class function TSaveSlotLocalRoutines.M_NormalizeSlashes(const AStr: string): string;
var
  LI: integer;
  LLastsl: boolean;
  LLen: integer;
begin
  LLastsl := true;
  result := '';
  for LI := 1 to length(AStr) do
  begin
    if not (AStr[LI] in ['/', '\']) then
    begin
      result := result + AStr[LI];
      LLastsl := false;
    end
    else
    begin
      if not LLastsl then
      begin
        result := result + '\';
        LLastsl := true;
      end;
    end;
  end;
  LLen := length(result);
  if LLen > 0 then
    if result[LLen] = '\' then
      setlength(result, LLen - 1);
end;

//==============================================================================
//
// M_SafeFilePath
//
//==============================================================================
// stile-ok: S10 ABasepath is changed by the routine
class function TSaveSlotRoutines.M_SafeFilePath(ABasepath: string; const ANewcomponent: string): string;
begin
  if ABasepath = '' then
    ABasepath := '.';

  // Always throw in a slash. M_NormalizeSlashes will remove it in the case
  // that either basepath or newcomponent includes a redundant slash at the
  // end or beginning respectively.
  result := TSaveSlotLocalRoutines.M_NormalizeSlashes(ABasepath + '\' + ANewcomponent);
end;

//==============================================================================
//
// M_MakeStrifeSaveDir
//
// haleyjd 20110211: Convenience routine
//
//==============================================================================
class function TSaveSlotRoutines.M_MakeStrifeSaveDir(const ASlotnum: integer; const AExtra: string): string;
begin
  TDelphiRoutines.sprintf(result, 'strfsav%d.ssg%s', [ASlotnum, AExtra]);
end;

//==============================================================================
//
// M_CreateSaveDirs
//
// haleyjd 20110210: Vanilla Strife went tits-up if it didn't have the full set
// of save folders which were created externally by the installer. fraggle says
// that's no good for Choco purposes, and I agree, so this routine will create
// the full set of folders under the configured savegamedir.
//
//==============================================================================
class procedure TSaveSlotRoutines.M_CreateSaveDirs(const ASavedir: string);
var
  LI: integer;
  LCompositedir: string;
begin
  for LI := 0 to 8 do
  begin
    // compose the full path by concatenating with savedir
    LCompositedir := M_SafeFilePath(ASavedir, M_MakeStrifeSaveDir(LI, ''));

    if not TDelphiRoutines.MkDir(LCompositedir) then
      I_Warning('M_CreateSaveDirs(): Can not create directory %s'#13#10, [LCompositedir]);
  end;
end;

end.
