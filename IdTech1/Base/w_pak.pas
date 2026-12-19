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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{
  The API of the PAK file system for the procedural modules of the engine (TPakStream and the
  PAK_* functions). The file system is TPakFileSystem (DelphiDoom.Pak.FileSystem), with the
  index and the rules of the paths of Framework\Formati\Wad; the composition root gives it with PAK_Configure.
  The classes of the engine receive IPakFileSystem from their constructor instead.
}

unit w_pak;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Wad.Pak.Types,
  DelphiDoom.Pak.Intf,
  DelphiDoom.Pak.Stream;

type
  pakmode_t = TPakLookupMode;

const
  pm_full = TPakLookupMode.Full;            // Full pathname match
  pm_short = TPakLookupMode.Short;          // Filename only match
  pm_prefered = TPakLookupMode.Preferred;   // Filename match but specified prefered directories


type
  /// <summary>A file of the PAK file system given by PAK_Configure (see TPakFileStream)</summary>
  TPakStream = class(TPakFileStream)
  public
    /// <summary>Opens a file by name; APrefDirs is the list of the preferred directories as a string</summary>
    constructor Create(const AFileName: string; AMode: pakmode_t; const APrefDirs: string = ''; const ADir: string = ''); overload;
    /// <summary>Opens a file by name, with the preferred directories in a list</summary>
    constructor Create(const AFileName: string; AMode: pakmode_t; const APrefList: TDStringList; const ADir: string = ''); overload;
    /// <summary>Opens the entry with that index of the file system</summary>
    constructor Create(const AIndex: integer); overload;
  end;

type
  stringparmproc_t = procedure(const atext: string);

//==============================================================================
//
// PAK_GetGlobalHash
//
//==============================================================================

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TPakRoutines = class sealed // stile-ok: S05 TPakStream e le routine PAK_* sono la stessa API storica
  public
    /// <summary>The directories of a list in a string, in a new list that the caller frees</summary>
    class function PAK_GetDirectoryListFromString(const APrefDirs: string): TDStringList; static;

    /// <summary>
    ///   Gives the unit the PAK file system. The composition root calls it before PAK_InitFileSystem
    /// </summary>
    class procedure PAK_Configure(const AFiles: IPakFileSystem; const AContainers: IPakContainers); static;

    /// <summary>Starts an empty PAK file system</summary>
    class procedure PAK_InitFileSystem; static;

    /// <summary>Closes the containers of the PAK file system and empties it</summary>
    class procedure PAK_ShutDown; static;

    /// <summary>Adds a PAK, PK3, PK4, WAD, WAD2/3 or a folder to the file system; false when it can not</summary>
    class function PAK_AddFile(const AFileName: string): boolean; static;

    /// <summary>Calls AProc with the text of every entry with that name, from the first added; gives the count</summary>
    class function PAK_StringIterator(const AFileName: string; AProc: stringparmproc_t): integer; static;

    /// <summary>Calls AProc with the name of every entry of the file system; gives how many they are</summary>
    class function PAK_FileNameIterator(AProc: stringparmproc_t): integer; static;

    /// <summary>The text of the last entry with that name, or an empty string</summary>
    class function PAK_ReadFileAsString(const AFileName: string): string; static;

    /// <summary>The texts of every entry with that name, each one followed by CR LF</summary>
    class function PAK_ReadAllFilesAsString(const AFileName: string): string; static;

    /// <summary>Adds the containers that were given before PAK_InitFileSystem</summary>
    class procedure PAK_LoadPendingPaks; static;
  end;


implementation

uses
  i_system,
  DelphiDoom.Wad.Pak.Names;

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TPakLocalRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      // the PAK file system of the engine, given by the composition root (PAK_Configure)
      pakfilesystem: IPakFileSystem = nil;
      pakcontainers: IPakContainers = nil;
    class function PAK_Files: IPakFileSystem; static;
    class function PAK_Containers: IPakContainers; static;
    class function PAK_DirectoryArray(const AList: TDStringList): TArray<string>; static;
  end;

//==============================================================================
//
// PAK_Files
//
//==============================================================================
class function TPakLocalRoutines.PAK_Files: IPakFileSystem;
begin
  if not Assigned(pakfilesystem) then
    I_Error('PAK_Files(): the PAK file system was not configured (PAK_Configure)');
  result := pakfilesystem;
end;

//==============================================================================
//
// PAK_Containers
//
//==============================================================================
class function TPakLocalRoutines.PAK_Containers: IPakContainers;
begin
  if not Assigned(pakcontainers) then
    I_Error('PAK_Containers(): the PAK file system was not configured (PAK_Configure)');
  result := pakcontainers;
end;

//==============================================================================
//
// PAK_DirectoryArray
//
//==============================================================================
class function TPakLocalRoutines.PAK_DirectoryArray(const AList: TDStringList): TArray<string>;
var
  LI: integer;
begin
  result := nil;
  if not Assigned(AList) then
    exit;
  SetLength(result, AList.Count);
  for LI := 0 to AList.Count - 1 do
    result[LI] := AList[LI];
end;

//==============================================================================
//
// PAK_GetDirectoryListFromString
//
//==============================================================================
class function TPakRoutines.PAK_GetDirectoryListFromString(const APrefDirs: string): TDStringList;
var
  LDir: string;
begin
  result := TDStringList.Create;
  for LDir in TPakNames.DirectoryList(APrefDirs) do
    result.Add(LDir);
end;

//==============================================================================
//
// TPakStream.Create
//
//==============================================================================
constructor TPakStream.Create(const AFileName: string; AMode: pakmode_t; const APrefList: TDStringList; const ADir: string = '');
begin
  inherited Create(TPakLocalRoutines.PAK_Files, AFileName, AMode, TPakLocalRoutines.PAK_DirectoryArray(APrefList), ADir);
end;

//==============================================================================
//
// TPakStream.Create
//
//==============================================================================
constructor TPakStream.Create(const AFileName: string; AMode: pakmode_t; const APrefDirs: string = ''; const ADir: string = '');
begin
  inherited Create(TPakLocalRoutines.PAK_Files, AFileName, AMode, TPakNames.DirectoryList(APrefDirs), ADir);
end;

//==============================================================================
//
// TPakStream.Create
//
//==============================================================================
constructor TPakStream.Create(const AIndex: integer);
begin
  inherited CreateEntry(TPakLocalRoutines.PAK_Files, AIndex);
end;

//==============================================================================
//
// PAK_Configure
//
//==============================================================================
class procedure TPakRoutines.PAK_Configure(const AFiles: IPakFileSystem; const AContainers: IPakContainers);
begin
  TPakLocalRoutines.pakfilesystem := AFiles;
  TPakLocalRoutines.pakcontainers := AContainers;
end;

//==============================================================================
//
// PAK_InitFileSystem
//
//==============================================================================
class procedure TPakRoutines.PAK_InitFileSystem;
begin
  TPakLocalRoutines.PAK_Containers.Initialize;
end;

//==============================================================================
//
// PAK_ShutDown
//
//==============================================================================
class procedure TPakRoutines.PAK_ShutDown;
begin
  TPakLocalRoutines.PAK_Containers.ShutDown;
end;

//==============================================================================
//
// PAK_LoadPendingPaks
//
//==============================================================================
class procedure TPakRoutines.PAK_LoadPendingPaks;
begin
  TPakLocalRoutines.PAK_Containers.LoadPending;
end;

//==============================================================================
//
// PAK_AddFile
//
//==============================================================================
class function TPakRoutines.PAK_AddFile(const AFileName: string): boolean;
begin
  result := TPakLocalRoutines.PAK_Containers.AddFile(AFileName);
end;

//==============================================================================
//
// PAK_StringIterator
//
//==============================================================================
class function TPakRoutines.PAK_StringIterator(const AFileName: string; AProc: stringparmproc_t): integer;
var
  LText: string;
begin
  result := 0;
  for LText in TPakLocalRoutines.PAK_Files.Texts(AFileName) do
  begin
    AProc(LText);
    inc(result);
  end;
end;

//==============================================================================
//
// PAK_FileNameIterator
//
//==============================================================================
class function TPakRoutines.PAK_FileNameIterator(AProc: stringparmproc_t): integer;
var
  LI: integer;
  LFiles: IPakFileSystem;
begin
  LFiles := TPakLocalRoutines.PAK_Files;
  result := LFiles.EntryCount;
  for LI := 0 to result - 1 do
    AProc(LFiles.EntryName(LI));
end;

//==============================================================================
//
// PAK_ReadFileAsString
//
//==============================================================================
class function TPakRoutines.PAK_ReadFileAsString(const AFileName: string): string;
begin
  result := TPakLocalRoutines.PAK_Files.ReadText(AFileName);
end;

//==============================================================================
//
// PAK_ReadAllFilesAsString
//
//==============================================================================
class function TPakRoutines.PAK_ReadAllFilesAsString(const AFileName: string): string;
begin
  result := TPakLocalRoutines.PAK_Files.ReadAllTexts(AFileName);
end;

end.
