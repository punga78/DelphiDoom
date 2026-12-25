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
//  WAD I/O functions.
//  Handles WAD file header, directory, lump I/O.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit w_wad;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Engine.Wad.Intf,
  DelphiDoom.Engine.Wad.Converter.Intf,
  DelphiDoom.Engine.Wad.Aliases.Intf,
  DelphiDoom.Engine.Renderer.WadFiles.Intf;

//
// TYPES
//

type
  char8_t = array[0..7] of AnsiChar;
  Pchar8_t = ^char8_t;

const
  IND_FLOOR = 1;
  IND_SPRITE = 2;
  IND_PATCH = 3;
  IND_VOXEL = 4;
  IND_HIRES = 5;
  IND_MAX = 6;
  TYPE_FLOOR = 1 shl IND_FLOOR;
  TYPE_SPRITE = 1 shl IND_SPRITE;
  TYPE_PATCH = 1 shl IND_PATCH;
  TYPE_VOXEL = 1 shl IND_VOXEL;
  TYPE_HIRES = 1 shl IND_HIRES;

type
  wadinfo_t = packed record // stile-ok: S06 nome storico condiviso con il progetto originale
    // Should be "IWAD" or "PWAD".
    identification: integer;
    numlumps: integer;
    infotableofs: integer;
  end;

  filelump_t = packed record // stile-ok: S05, S06 tipi storici del formato WAD accanto alla classe delle routine
    filepos: integer;
    size: integer;
    name: char8_t;
  end;
  Tfilelump_tArray = packed array[0..$FFFF] of filelump_t;
  Pfilelump_tArray = ^Tfilelump_tArray;

//
// WADFILE I/O related stuff.
//
  lumpinfo_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
    handle: TDStream;
    position: integer;
    size: integer;
    flags: Cardinal;
    case integer of
      0: (name: char8_t);
      1: (v1, v2: integer);
    end;

  Plumpinfo_t = ^lumpinfo_t;
  lumpinfo_tArray = array[0..$FFFF] of lumpinfo_t;
  Plumpinfo_tArray = ^lumpinfo_tArray;

type
  name8_t = record // stile-ok: S06 nome storico condiviso con il progetto originale
    case integer of
      0: (s: char8_t);
      1: (x: array[0..1] of integer);
    end;


const
  F_ORIGIN_WAD = 0;
  F_ORIGIN_PAK = 1;

//==============================================================================
//
// W_LumpIsNamed
// True when the lump has exactly that name
//
//==============================================================================

//==============================================================================
//
// W_CacheLumpNum2
//
//==============================================================================

const
  IWAD = integer(Ord('I') or
                (Ord('W') shl 8) or
                (Ord('A') shl 16) or
                (Ord('D') shl 24));

  PWAD = integer(Ord('P') or
                (Ord('W') shl 8) or
                (Ord('A') shl 16) or
                (Ord('D') shl 24));

// DelphiDoom specific
  DWAD = integer(Ord('D') or
                (Ord('W') shl 8) or
                (Ord('A') shl 16) or
                (Ord('D') shl 24));

type
  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #185,
  ///   wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TWadRoutines = class sealed
  public
    /// <summary>The characters of a name of 8 characters up to the first #0</summary>
    class function char8tostring(ASource: char8_t): string; static;

    /// <summary>A name of 8 characters from a string of at most 8 (I_Error when longer), padded with #0</summary>
    class function stringtochar8(const ASource: string): char8_t; static;

    /// <summary>
    ///   Gives the unit the WAD services it works on. The composition root calls it before anything else of this unit
    /// </summary>
    class procedure W_Configure(const AServices: IEngineWadServices); static;

    /// <summary>
    ///   Gives the unit the converter of the data container of the game (Radix: RADIX.DAT, Speed: SPEEDH.JCL);
    ///   a game whose data are WADs does not call it
    /// </summary>
    class procedure W_ConfigureConverter(const AConverter: IEngineWadConverter); static;

    /// <summary>
    ///   Gives the unit the other names of the lumps of the game (Radix: the names of RADIX.DAT, longer than
    ///   8 characters); a game without them does not call it
    /// </summary>
    class procedure W_ConfigureAliases(const AAliases: IEngineLumpAliases); static;

    /// <summary>
    ///   Gives the unit the extensions of the renderer of the program that hold a WAD (OpenGL: the nodes of glBSP,
    ///   '.GWA'); the composition root calls it before W_InitMultipleFiles
    /// </summary>
    class procedure W_ConfigureRendererFiles(const AFiles: IEngineRendererWadFiles); static;

    /// <summary>
    ///   Opens the files of the list (a later file overrides the lumps of the earlier ones), sets up the cache of
    ///   the lumps and loads the WADs found in the PAK files; gives the number of lumps
    /// </summary>
    class function W_InitMultipleFiles(const AFileNames: TDStringList): integer; static;

    /// <summary>Frees the directory, the cache of the lumps and the WADs loaded at run time</summary>
    class procedure W_ShutDown; static;

    /// <summary>Flushes the reloadable lumps in memory (file given with '~') and reads its directory again</summary>
    class procedure W_Reload; static;

    /// <summary>
    ///   Adds a WAD while the game runs, from a file (F_ORIGIN_WAD) or from the PAK file system (F_ORIGIN_PAK)
    /// </summary>
    class procedure W_RuntimeLoad(AFileName: string; const AOrigin: integer); static; // stile-ok: S10 modifica la copia

    /// <summary>A WAD found in a PAK file, that W_InitMultipleFiles loads after the other files</summary>
    class procedure W_AddPendingWADfromPAK(const AFileName: string); static;

    /// <summary>The number of lumps of the directory</summary>
    class function W_NumLumps: integer; static;

    /// <summary>
    ///   The last lump with that name (-1 when none); AFlags limits it to the lumps between marker pairs of those
    ///   TYPE_* kinds (0 means any)
    /// </summary>
    class function W_CheckNumForName(const AName: string; const AFlags: Cardinal = $0): integer; static;

    /// <summary>The last lump with that name between AFirst and ALast, included (-1 when none)</summary>
    class function W_CheckNumForName2(const AName: string; AFirst: integer; ALast: integer): integer; static;

    /// <summary>The first lump with that name (-1 when none)</summary>
    class function W_CheckFirstNumForName(const AName: string): integer; static;

    /// <summary>As W_CheckNumForName, with I_Error when the lump is not found</summary>
    class function W_GetNumForName(const AName: string; const AFlags: Cardinal = $0): integer; static;

    /// <summary>As W_CheckFirstNumForName, with I_Error when the lump is not found</summary>
    class function W_GetFirstNumForName(const AName: string): integer; static;

    /// <summary>The name of the lump</summary>
    class function W_GetNameForNum(const ALump: integer): char8_t; static;

    /// <summary>TYPE_* bits of the marker pairs (F_START/F_END, S_START/S_END, ...) around the lump</summary>
    class function W_LumpFlags(const ALump: integer): Cardinal; static;

    /// <summary>The size of the lump in bytes</summary>
    class function W_LumpLength(const ALump: integer): integer; static;

    /// <summary>The CRC32 of the bytes of the lump, in hexadecimal</summary>
    class function W_LumpCRC32(const ALump: integer): string; static;

    /// <summary>Reads the bytes of the lump into ADest, that has room for W_LumpLength bytes</summary>
    class procedure W_ReadLump(const ALump: integer; ADest: pointer); static;

    /// <summary>The bytes of the lump in the zone, read once and kept in the cache with the tag ATag</summary>
    class function W_CacheLumpNum(const ALump: integer; const ATag: integer): pointer; static;

    /// <summary>As W_CacheLumpNum, for the lump that W_GetNumForName finds</summary>
    class function W_CacheLumpName(const AName: string; const ATag: integer; const AFlags: Cardinal = $0): pointer; static;

    /// <summary>The bytes of the lump as a text</summary>
    class function W_TextLumpNum(const ALump: integer): string; static;

    /// <summary>The bytes of the lump that W_GetNumForName finds, as a text</summary>
    class function W_TextLumpName(const AName: string): string; static;

    /// <summary>The base name of the file (no directory and no extension, at most 8 characters) in ADest</summary>
    class procedure ExtractFileBase8(const APath: string; var ADest: char8_t); static;
  end;


implementation

uses
  i_system,
  w_pak,
  z_zone,
  DelphiDoom.MathCore.Crc32,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Text,
  DelphiDoom.Wad.FileBase;

//
// The directory of the lumps is kept by the WAD library (Framework\Formati\Wad): it reads the
// directories of the files, orders the lumps, finds them by name and knows which
// ones are between the F_START/F_END, S_START/S_END, ... marker pairs.
// lumpinfo[] is a view of it that W_SyncLumpInfo makes again whenever the
// directory changes: the rest of the engine reads it, nobody else writes it.
// The bytes of the lumps are still read through the streams of the engine.
//
type
  /// <summary>Global state of the unit (issue #266, wave 11)</summary>
  TWadData = class sealed
  public
    class var
      // The engine stream of each source of the directory (nil for a reloadable file)
      wad_handles: array of TDStream;
      reloadname: string;
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const

      wad_services: IEngineWadServices = nil;
      wad_converter: IEngineWadConverter = nil;
      wad_aliases: IEngineLumpAliases = nil;
      wad_directory: IWadDirectory = nil;
      wad_finder: IWadFinder = nil;
      wad_reader: ILumpReader = nil;
      // issue #252: last, so that the data before it keep their addresses
      wad_renderer_files: IEngineRendererWadFiles = nil;
    class var
      lumpinfo: Plumpinfo_tArray; // a view of wad_directory, written only by W_SyncLumpInfo
      lumpcache: PPointerArray;
      numlumps: integer;
      lumpinfoalloc: integer; // lumps that lumpinfo has room for
      lumpcacherealsize: integer;
      reloadlump: integer;
      reloadsource: integer;
      rtllist: TDStringList; // JVAL: Runtime wads
      pendingwadsfrompak: TDStringList;
  end;

// Location of each lump on disk.

type
  /// <summary>
  ///   The routines that only this unit calls, as static methods with the text and the names of the old free routines
  ///   (issue #185, wave 11): same unit, no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  TWadLocalRoutines = class sealed
  public
    class function filelength(AHandle: TCachedFile): integer; static;
    class procedure ExtractFileBase(const APath: string; var ADest: string); static;
    class procedure W_SyncLumpInfo; static;
    class function W_CreateWadSource(const AName: string; AHandle: TDStream; const ASingleLump: boolean): IWadSource; static;
    class function W_AddFile(var AFileName: string): TDStream; static;
    class procedure W_FreeRuntimeList; static;
  end;

//==============================================================================
//
// char8tostring
//
//==============================================================================
class function TWadRoutines.char8tostring(ASource: char8_t): string;
var
  LI: integer;
begin
  result := '';
  LI := 0;
  while (LI < 8) and (ASource[LI] <> #0) do
  begin
    result := result + ASource[LI];
    inc(LI);
  end;
end;

//==============================================================================
//
// stringtochar8
//
//==============================================================================
class function TWadRoutines.stringtochar8(const ASource: string): char8_t;
var
  LI: integer;
  LLen: integer;
begin
  LLen := length(ASource);
  if LLen > 8 then
    I_Error('stringtochar8(): length of %s is > 8', [ASource]);

  LI := 1;
  while (LI <= LLen) do
  begin
    result[LI - 1] := AnsiChar(ASource[LI]);
    inc(LI);
  end;

  for LI := LLen to 7 do
    result[LI] := #0;
end;

//==============================================================================
//
// filelength
//
//==============================================================================
class function TWadLocalRoutines.filelength(AHandle: TCachedFile): integer;
begin
  try
    result := AHandle.Size;
  except
    result := 0;
    I_Error('filelength(): Error fstating');
  end;
end;

//==============================================================================
//
// ExtractFileBase
//
//==============================================================================
class procedure TWadLocalRoutines.ExtractFileBase(const APath: string; var ADest: string);
begin
  // the rule of the base name is TWadFileBase of Framework\Formati\Wad
  try
    ADest := TWadFileBase.Extract(APath);
  except
    on E: EWadException do
      I_Error('ExtractFileBase(): Filename base of %s >8 chars', [APath]);
  end;
end;

//==============================================================================
//
// ExtractFileBase8
//
//==============================================================================
class procedure TWadRoutines.ExtractFileBase8(const APath: string; var ADest: char8_t);
var
  LDst: string;
begin
  LDst := char8tostring(ADest);
  TWadLocalRoutines.ExtractFileBase(APath, LDst);
  ADest := stringtochar8(LDst);
end;

//==============================================================================
//
// W_SyncLumpInfo
// Makes lumpinfo[] again from the directory of the library
//
//==============================================================================
class procedure TWadLocalRoutines.W_SyncLumpInfo;
var
  LI: integer;
  LCount: integer;
  LLumpPointer: Plumpinfo_t;
begin
  LCount := TWadData.wad_directory.Count;
  if LCount <> TWadData.lumpinfoalloc then
  begin
    TDelphiRoutines.realloc(pointer(TWadData.lumpinfo), TWadData.lumpinfoalloc * SizeOf(lumpinfo_t), LCount * SizeOf(lumpinfo_t));
    TWadData.lumpinfoalloc := LCount;
  end;

  if not Assigned(TWadData.lumpinfo) and (LCount > 0) then
    I_Error('W_SyncLumpInfo(): Couldn''t realloc lumpinfo');

  for LI := 0 to LCount - 1 do
  begin
    LLumpPointer := @TWadData.lumpinfo[LI];
    LLumpPointer.handle := TWadData.wad_handles[TWadData.wad_directory.LumpSourceIndex(LI)];
    LLumpPointer.position := TWadData.wad_directory.LumpOffset(LI);
    LLumpPointer.size := TWadData.wad_directory.LumpSize(LI);
    LLumpPointer.flags := TWadData.wad_directory.LumpFlags(LI);
    LLumpPointer.name := TWadRoutines.stringtochar8(TWadData.wad_directory.LumpName(LI));
  end;

  TWadData.numlumps := LCount;
  if Assigned(TWadData.wad_aliases) then
    TWadData.wad_aliases.Reset;
end;

//==============================================================================
//
// W_CreateWadSource
// A source of the library over a stream of the engine. The source owns the
// adapter, not the stream
//
//==============================================================================
class function TWadLocalRoutines.W_CreateWadSource(const AName: string; AHandle: TDStream; const ASingleLump: boolean): IWadSource;
begin
  result := TWadData.wad_services.OpenStream(AName, AHandle, ASingleLump);
end;

//==============================================================================
//
// LUMP BASED ROUTINES.
//

//
// W_AddFile
// All files are optional, but at least one file must be
//  found (PWAD, if all required lumps are present).
// Files with a .wad extension are wadlink files
//  with multiple lumps.
// Other files are single lumps with the base filename
//  for the lump name.
//
// If filename starts with a tilde, the file is handled
//  specially to allow map reloads.
// But: the reload feature is a fragile hack...

//==============================================================================
//
// W_AddFile
//
//==============================================================================
class function TWadLocalRoutines.W_AddFile(var AFileName: string): TDStream;
var
  LHeader: wadinfo_t;
  LHandle: TCachedFile;
  LExt: string;
  LIsWad: boolean;
  LSource: IWadSource;
  LBase8: char8_t;
  LConverted: TArray<Byte>;
  LMemory: TDMemoryStream;
begin
  // open the file and add to directory
  // handle reload indicator.
  if AFileName[1] = '~' then
  begin
    TWadData.reloadname := Copy(AFileName, 2, Length(AFileName) - 1);
    Delete(AFileName, 1, 1);
    TWadData.reloadlump := TWadData.numlumps;
    TWadData.reloadsource := TWadData.wad_directory.SourceCount;
  end
  else
    TWadData.reloadname := '';

  if not TDelphiRoutines.fexists(AFileName) then
  begin
    I_Warning('W_AddFile(): File %s does not exist'#13#10, [AFileName]);
    result := nil;
    exit;
  end;

  if Assigned(TWadData.wad_converter) and
    ((TDelphiRoutines.strupper(TDelphiRoutines.fext(AFileName)) = '.DAT') or (TDelphiRoutines.strupper(TDelphiRoutines.fext(AFileName)) = '.JCL')) and
    TWadData.wad_converter.TryConvert(AFileName, LConverted) then
  begin
    // the data of the game are not a WAD: the translated lumps are one, in memory
    LMemory := TDMemoryStream.Create;
    LMemory.Write(LConverted[0], Length(LConverted));
    LMemory.Seek(0, sFromBeginning);
    result := LMemory;
    LSource := W_CreateWadSource(AFileName, LMemory, false);
    TConsolePrinter.Printf(' adding %s (%d lump' + TDelphiRoutines.decide(LSource.Count = 1, '', 's') + ' translated)'#13#10, [AFileName, LSource.Count]);
    TWadData.wad_directory.AddSource(LSource);
    SetLength(TWadData.wad_handles, TWadData.wad_directory.SourceCount);
    TWadData.wad_handles[High(TWadData.wad_handles)] := LMemory;
    W_SyncLumpInfo;
    exit;
  end;

  try
    LHandle := TCachedFile.Create(AFileName, fOpenReadOnly);
  except
    I_Warning('W_AddFile(): couldn''t open %s'#13#10, [AFileName]);
    result := nil;
    exit;
  end;

  result := LHandle;

  LHandle.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;

  LExt := TDelphiRoutines.strupper(TDelphiRoutines.fext(AFileName));

  LIsWad := false;
  if LExt = '.OUT' then
  begin
    // Potential WAD file
    LHandle.Read(LHeader, SizeOf(LHeader));
    if (LHeader.identification = IWAD) or
       (LHeader.identification = PWAD) or
       (LHeader.identification = DWAD) then
      LIsWad := true;
    LHandle.Seek(0, sFromBeginning);
  end;

  // the last test is asked only when the others hold, as the branch of OpenGL did
  if not LIsWad and (LExt <> '.WAD') and (LExt <> '.IWAD') and (LExt <> '.SWD') and
    not TWadData.wad_renderer_files.OpensAsWad(LExt) then
  begin
    // single lump file, named after the file
    TDelphiRoutines.ZeroMemory(@LBase8, SizeOf(LBase8));
    TWadRoutines.ExtractFileBase8(AFileName, LBase8);
    LSource := W_CreateWadSource(TWadRoutines.char8tostring(LBase8) + '.lmp', LHandle, true);
    TConsolePrinter.Printf(' adding %s'#13#10, [AFileName]);
  end
  else
  begin
    // WAD file: IWAD, PWAD or the DelphiDoom system DWAD
    try
      LSource := W_CreateWadSource(AFileName, LHandle, false);
    except
      on E: EWadException do
        I_Error('W_AddFile(): Wad file %s doesn''t have IWAD, PWAD or DWAD id, or is damaged: %s'#13#10, [AFileName, E.Message]);
    end;
    TConsolePrinter.Printf(' adding %s (%d lump' + TDelphiRoutines.decide(LSource.Count = 1, '', 's') + ')'#13#10, [AFileName, LSource.Count]);
  end;

  if TWadData.reloadname <> '' then
    // the file is not kept open: it is opened again whenever a lump is read
    LSource := TWadData.wad_services.MakeReloadable(AFileName, LSource);

  TWadData.wad_directory.AddSource(LSource);
  SetLength(TWadData.wad_handles, TWadData.wad_directory.SourceCount);
  if TWadData.reloadname <> '' then
  begin
    TWadData.wad_handles[High(TWadData.wad_handles)] := nil;
    LHandle.Free;
  end
  else
    TWadData.wad_handles[High(TWadData.wad_handles)] := LHandle;

  W_SyncLumpInfo;
end;

//==============================================================================
//
// W_Reload
// Flushes any of the reloadable lumps in memory
//  and reloads the directory.
//
//==============================================================================
class procedure TWadRoutines.W_Reload;
var
  LLumpCount: integer;
  LI: integer;
  LHandle: TCachedFile;
  LSource: IWadSource;
begin
  if TWadData.reloadname = '' then
    exit;

  if not TDelphiRoutines.fexists(TWadData.reloadname) then
    I_Error('W_Reload(): File %s does not exist'#13#10, [TWadData.reloadname]);

  LHandle := nil;
  try
    LHandle := TCachedFile.Create(TWadData.reloadname, fOpenReadOnly);
  except
    LHandle.Free;
    I_Error('W_Reload(): couldn''t open %s', [TWadData.reloadname]);
  end;

  LHandle.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;

  try
    LSource := TWadLocalRoutines.W_CreateWadSource(TWadData.reloadname, LHandle, false);
    LLumpCount := LSource.Count;
    if LLumpCount <> TWadData.wad_directory.Sources[TWadData.reloadsource].Count then
      I_Error('W_Reload(): File %s has %d lumps, it had %d'#13#10,
        [TWadData.reloadname, LLumpCount, TWadData.wad_directory.Sources[TWadData.reloadsource].Count]);

    // Flush the lumps that change
    for LI := TWadData.reloadlump to TWadData.reloadlump + LLumpCount - 1 do
      if Assigned(TWadData.lumpcache[LI]) then
        TZoneRoutines.Z_Free(TWadData.lumpcache[LI]);

    TWadData.wad_directory.ReplaceSource(TWadData.reloadsource, TWadData.wad_services.MakeReloadable(TWadData.reloadname, LSource));
  except
    on E: EWadException do
      I_Error('W_Reload(): %s'#13#10, [E.Message]);
  end;

  // The file is opened again whenever a lump is read
  LHandle.Free;

  TWadLocalRoutines.W_SyncLumpInfo;
end;

type
  rtlinfo_t = class // stile-ok: S06 nome storico condiviso con il progetto originale
    filename: string;
    startlump: integer;
    numlumps: integer;
    sourceindex: integer;
    stream: TDStream;
    constructor Create(const AName: string); virtual;
    destructor Destroy; override;
  end;

//==============================================================================
//
// rtlinfo_t.Create
//
//==============================================================================
constructor rtlinfo_t.Create(const AName: string);
begin
  filename := AName;
  startlump := -1;
  numlumps := -1;
  sourceindex := -1;
  stream := nil;
end;

//==============================================================================
//
// rtlinfo_t.Destroy
//
//==============================================================================
destructor rtlinfo_t.Destroy;
begin
  stream.Free;
  inherited;
end;

//==============================================================================
//
// W_FreeRuntimeList
// Frees the WADs loaded at run time (their streams too) and the list itself
//
//==============================================================================
class procedure TWadLocalRoutines.W_FreeRuntimeList;
var
  LI: integer;
begin
  if not Assigned(TWadData.rtllist) then
    exit;

  for LI := 0 to TWadData.rtllist.Count - 1 do
    TWadData.rtllist.Objects[LI].Free;
  TWadData.rtllist.Free;
  TWadData.rtllist := nil;
end;

//==============================================================================
//
// W_RuntimeLoad
//
//==============================================================================
// stile-ok: S10 la routine modifica la sua copia (strupperproc)
class procedure TWadRoutines.W_RuntimeLoad(AFileName: string; const AOrigin: integer);
var
  LLumpCount: integer;
  LI: integer;
  LHandle: TDStream;
  LIdx: integer;
  LRtlInf: rtlinfo_t;
  LStart, LFinish: integer;
  LOldCache: pointer;
  LIoRet: integer;
  LSource: IWadSource;
begin
  TConsolePrinter.Printf('W_RuntimeLoad(): adding %s'#13#10, [AFileName]);

  TDelphiRoutines.strupperproc(AFileName);

  if AOrigin = F_ORIGIN_WAD then
    if not TDelphiRoutines.fexists(AFileName) then
    begin
      I_Warning('W_RuntimeLoad(): File %s does not exist'#13#10, [AFileName]);
      exit;
    end;

  if not Assigned(TWadData.rtllist) then
    TWadData.rtllist := TDStringList.Create;

  LHandle := nil;
  try
    if AOrigin = F_ORIGIN_WAD then
      LHandle := TCachedFile.Create(AFileName, fOpenReadOnly)
    else
      LHandle := TPakStream.Create(AFileName, pm_full);
  except
    LHandle.Free;
    I_Warning('W_RuntimeLoad(): couldn''t open %s'#13#10, [AFileName]);
    exit;
  end;

  LIoRet := LHandle.IOResult;
  if LIoRet <> 0 then
  begin
    I_Warning('W_RuntimeLoad(): couldn''t open %s, IOResult = %d'#13#10, [AFileName, LIoRet]);
    LHandle.Free;
    exit;
  end;

  LHandle.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;

  try
    LSource := TWadLocalRoutines.W_CreateWadSource(AFileName, LHandle, false);
  except
    on E: EWadException do
    begin
      I_Warning('W_RuntimeLoad(): %s is not a valid WAD: %s'#13#10, [AFileName, E.Message]);
      LHandle.Free;
      exit;
    end;
  end;
  LLumpCount := LSource.Count;

  LIdx := TWadData.rtllist.IndexOf(AFileName);
  if LIdx < 0 then
  begin
    LIdx := TWadData.rtllist.Add(AFileName);
    LRtlInf := rtlinfo_t.Create(AFileName);
    TWadData.rtllist.Objects[LIdx] := LRtlInf;
  end
  else
    LRtlInf := TWadData.rtllist.Objects[LIdx] as rtlinfo_t;

  if (LRtlInf.startlump >= 0) and (LRtlInf.numlumps = LLumpCount) then
  begin
    // The same file again: the lumps keep their numbers
    LStart := LRtlInf.startlump;
    LFinish := LStart + LLumpCount - 1;
    TWadData.wad_directory.ReplaceSource(LRtlInf.sourceindex, LSource);
    TWadData.wad_handles[LRtlInf.sourceindex] := LHandle;
  end
  else
  begin
    if TWadData.lumpcacherealsize < TWadData.numlumps + LLumpCount then
    begin
      LOldCache := @TWadData.lumpcache[0];
      TDelphiRoutines.realloc(pointer(TWadData.lumpcache), TWadData.lumpcacherealsize * SizeOf(pointer), (TWadData.numlumps + LLumpCount + 1024) * SizeOf(pointer));
      TWadData.lumpcacherealsize := TWadData.numlumps + LLumpCount + 1024;

      // The blocks of the zone that are used by the lumps follow the table if it moved
      if @TWadData.lumpcache[0] <> LOldCache then
        TZoneRoutines.Z_MoveUsers(LOldCache, TWadData.numlumps * SizeOf(pointer), @TWadData.lumpcache[0]);
    end;

    LStart := TWadData.numlumps;
    LFinish := LStart + LLumpCount - 1;
    for LI := LStart to LFinish do
      TWadData.lumpcache[LI] := nil;

    LRtlInf.startlump := LStart;
    LRtlInf.numlumps := LLumpCount;
    LRtlInf.sourceindex := TWadData.wad_directory.SourceCount;
    TWadData.wad_directory.AddSource(LSource);
    SetLength(TWadData.wad_handles, TWadData.wad_directory.SourceCount);
    TWadData.wad_handles[High(TWadData.wad_handles)] := LHandle;
  end;
  if Assigned(LRtlInf.stream) then
    LRtlInf.stream.Free;
  LRtlInf.stream := LHandle;

  // The lumps that were in memory are not the new ones
  for LI := LStart to LFinish do
    if Assigned(TWadData.lumpcache[LI]) then
      TZoneRoutines.Z_Free(TWadData.lumpcache[LI]);

  TWadLocalRoutines.W_SyncLumpInfo;
end;

//==============================================================================
//
// W_AddPendingWADfromPAK
//
//==============================================================================
class procedure TWadRoutines.W_AddPendingWADfromPAK(const AFileName: string);
begin
  if not Assigned(TWadData.pendingwadsfrompak) then
    TWadData.pendingwadsfrompak := TDStringList.Create;
  TWadData.pendingwadsfrompak.Add(AFileName);
end;

//==============================================================================
//
// W_Configure
//
//==============================================================================
class procedure TWadRoutines.W_Configure(const AServices: IEngineWadServices);
begin
  TWadData.wad_services := AServices;
end;

//==============================================================================
//
// W_ConfigureConverter
//
//==============================================================================
class procedure TWadRoutines.W_ConfigureConverter(const AConverter: IEngineWadConverter);
begin
  TWadData.wad_converter := AConverter;
end;

//==============================================================================
//
// W_ConfigureAliases
//
//==============================================================================
class procedure TWadRoutines.W_ConfigureAliases(const AAliases: IEngineLumpAliases);
begin
  TWadData.wad_aliases := AAliases;
end;

//==============================================================================
//
// W_ConfigureRendererFiles
//
//==============================================================================
class procedure TWadRoutines.W_ConfigureRendererFiles(const AFiles: IEngineRendererWadFiles);
begin
  TWadData.wad_renderer_files := AFiles;
end;

//==============================================================================
//
// W_InitMultipleFiles
// Pass a null terminated list of files to use.
// All files are optional, but at least one file
//  must be found.
// Files with a .wad extension are idlink files
//  with multiple lumps.
// Other files are single lumps with the base filename
//  for the lump name.
// Lump names can appear multiple times.
// The name searcher looks backwards, so a later file
//  does override all earlier ones.
//
//==============================================================================
class function TWadRoutines.W_InitMultipleFiles(const AFileNames: TDStringList): integer;
var
  LSize: integer;
  LFileName: string;
  LI: integer;
begin
  // the entries are those of the old directory (start lump, source index): W_RuntimeLoad makes the list again
  TWadLocalRoutines.W_FreeRuntimeList;

  if not Assigned(TWadData.wad_services) then
    I_Error('W_InitMultipleFiles(): the WAD services were not configured (W_Configure)');
  if not Assigned(TWadData.wad_renderer_files) then
    I_Error('W_InitMultipleFiles(): the files of the renderer were not configured (W_ConfigureRendererFiles)');
  TWadData.wad_directory := TWadData.wad_services.CreateDirectory;
  TWadData.wad_finder := TWadData.wad_services.CreateFinder(TWadData.wad_directory);
  TWadData.wad_reader := TWadData.wad_services.CreateReader(TWadData.wad_directory);
  SetLength(TWadData.wad_handles, 0);

  // open all the files, load headers, and count lumps
  TWadData.numlumps := 0;

  for LI := 0 to AFileNames.Count - 1 do
  begin
    LFileName := AFileNames[LI];
    AFileNames.Objects[LI] := TWadLocalRoutines.W_AddFile(LFileName);
    AFileNames[LI] := LFileName;
  end;

  result := TWadData.numlumps;

  if result > 0 then
  begin
    // set up caching
    TWadData.lumpcacherealsize := TWadData.numlumps + 1024;
    LSize := TWadData.lumpcacherealsize * SizeOf(pointer);
    TWadData.lumpcache := TDelphiRoutines.mallocz(LSize);

    if not Assigned(TWadData.lumpcache) then
      I_Error('W_InitMultipleFiles(): Couldn''t allocate lumpcache');

  end;

  if Assigned(TWadData.pendingwadsfrompak) then
  begin
    for LI := 0 to TWadData.pendingwadsfrompak.Count - 1 do
      W_RuntimeLoad(TWadData.pendingwadsfrompak.Strings[LI], F_ORIGIN_PAK);
    TWadData.pendingwadsfrompak.Clear;
  end;
end;

//==============================================================================
//
// W_ShutDown
//
//==============================================================================
class procedure TWadRoutines.W_ShutDown;
begin
  if Assigned(TWadData.pendingwadsfrompak) then
    TWadData.pendingwadsfrompak.Free;

  TDelphiRoutines.memfree(pointer(TWadData.lumpcache), TWadData.lumpcacherealsize * SizeOf(pointer));
  TDelphiRoutines.memfree(pointer(TWadData.lumpinfo), TWadData.lumpinfoalloc * SizeOf(lumpinfo_t));
  TWadData.lumpinfoalloc := 0;
  TWadData.wad_reader := nil;
  TWadData.wad_finder := nil;
  TWadData.wad_directory := nil;
  SetLength(TWadData.wad_handles, 0);
  TWadLocalRoutines.W_FreeRuntimeList;
end;

//==============================================================================
//
// W_NumLumps
//
//==============================================================================
class function TWadRoutines.W_NumLumps: integer;
begin
  result := TWadData.numlumps;
end;

//==============================================================================
//
// W_CheckNumForName
// Returns -1 if name not found.
//
//==============================================================================
class function TWadRoutines.W_CheckNumForName(const AName: string; const AFlags: Cardinal = $0): integer;
var
  LName: string;
begin
  LName := AName;
  // a game can call a lump with another name (Radix: the name of the picture in RADIX.DAT)
  if Assigned(TWadData.wad_aliases) and (Length(LName) > 8) then
  begin
    if TWadData.wad_aliases.TryResolve(AName, LName) then
      result := TWadData.wad_finder.CheckNumForName(LName, AFlags)
    else
      result := -1;
    exit;
  end;

  if Length(LName) > 8 then // JVAL: Original an I_Error ocurred. Now we call I_DevError
  begin
    I_Warning('W_CheckNumForName(): name string has more than 8 characters: %s'#13#10, [AName]);
    SetLength(LName, 8);
  end;

  // the last lump with the name takes precedence (case insensitive)
  result := TWadData.wad_finder.CheckNumForName(LName, AFlags);
  if (result = -1) and Assigned(TWadData.wad_aliases) then
    if TWadData.wad_aliases.TryResolve(AName, LName) then
      result := TWadData.wad_finder.CheckNumForName(LName, AFlags);
end;

//==============================================================================
//
// W_CheckFirstNumForName
//
//==============================================================================
class function TWadRoutines.W_CheckFirstNumForName(const AName: string): integer;
var
  LName: string;
begin
  LName := AName;
  if Length(LName) > 8 then // JVAL: Original an I_Error ocurred. Now we call I_DevError
  begin
    I_DevError('W_CheckNumForName(): name string has more than 8 characters: %s'#13#10, [AName]);
    SetLength(LName, 8);
  end;

  result := TWadData.wad_finder.CheckFirstNumForName(LName);
end;

//==============================================================================
//
// W_CheckNumForName2
//
//==============================================================================
class function TWadRoutines.W_CheckNumForName2(const AName: string; AFirst: integer; ALast: integer): integer;
var
  LName: string;
begin
  LName := AName;
  if Length(LName) > 8 then // JVAL: Original an I_Error ocurred. Now we call I_DevError
  begin
    I_DevError('W_CheckNumForName(): name string has more than 8 characters: %s'#13#10, [AName]);
    SetLength(LName, 8);
  end;

  result := TWadData.wad_finder.CheckNumForNameInRange(LName, AFirst, ALast);
end;

//==============================================================================
//
// W_GetNumForName
// Calls W_CheckNumForName, but bombs out if not found.
//
//==============================================================================
class function TWadRoutines.W_GetNumForName(const AName: string; const AFlags: Cardinal = $0): integer;
begin
  result := W_CheckNumForName(AName, AFlags);
  if result = -1 then
    I_Error('W_GetNumForName(): %s not found!', [AName]);
end;

//==============================================================================
//
// W_GetFirstNumForName
//
//==============================================================================
class function TWadRoutines.W_GetFirstNumForName(const AName: string): integer;
begin
  result := W_CheckFirstNumForName(AName);
  if result = -1 then
    I_Error('W_GetNumForName(): %s not found!', [AName]);
end;

//==============================================================================
//
// W_GetNameForNum
//
//==============================================================================
class function TWadRoutines.W_GetNameForNum(const ALump: integer): char8_t;
begin
  result := TWadData.lumpinfo[ALump].name;
end;

//==============================================================================
//
// W_LumpFlags
//
//==============================================================================
class function TWadRoutines.W_LumpFlags(const ALump: integer): Cardinal;
begin
  if (ALump < 0) or (ALump >= TWadData.numlumps) then
    I_Error('W_LumpFlags(): %d is not a lump (numlumps = %d)', [ALump, TWadData.numlumps]);

  result := TWadData.lumpinfo[ALump].flags;
end;

//==============================================================================
//
// W_LumpLength
//
//==============================================================================
class function TWadRoutines.W_LumpLength(const ALump: integer): integer;
begin
  if ALump >= TWadData.numlumps then
    I_Error('W_LumpLength(): %d >= numlumps', [ALump]);

  result := TWadData.lumpinfo[ALump].size;
end;

//==============================================================================
//
// W_LumpCRC32
// The CRC-32 of the bytes of a lump (TCrc32 of Framework\Matematica\MathCore) in 8 hexadecimal
// digits in lower case; 'DEADDEAD' if lump < 0 (the old GetLumpCRC32 of m_crc32)
//
//==============================================================================
class function TWadRoutines.W_LumpCRC32(const ALump: integer): string;
var
  LData: pointer;
begin
  if ALump < 0 then
  begin
    result := 'DEADDEAD';
    exit;
  end;
  LData := W_CacheLumpNum(ALump, PU_STATIC);
  result := TCrc32.ToHex(TCrc32.Calculate(LData^, W_LumpLength(ALump)));
  TZoneRoutines.Z_ChangeTag(LData, PU_CACHE);
end;

//==============================================================================
//
// W_ReadLump
// Loads the lump into the given buffer,
//  which must be >= W_LumpLength().
//
//==============================================================================
class procedure TWadRoutines.W_ReadLump(const ALump: integer; ADest: pointer);
begin
  if ALump >= TWadData.numlumps then
    I_Error('W_ReadLump(): %d >= numlumps', [ALump]);

  // straight from the source of the lump into dest: the library checks that the lump is in the file
  try
    TWadData.wad_reader.ReadLumpInto(ALump, ADest);
  except
    on E: EWadException do
      I_Error('W_ReadLump(): lump %d: %s', [ALump, E.Message]);
  end;
end;

//==============================================================================
//
// W_CacheLumpNum
//
//==============================================================================
class function TWadRoutines.W_CacheLumpNum(const ALump: integer; const ATag: integer): pointer;
begin
  if ALump >= TWadData.numlumps then
    I_Error('W_CacheLumpNum(): lump = %d, >= numlumps', [ALump]);

  if ALump < 0 then
    I_Error('W_CacheLumpNum(): lump = %d, < 0', [ALump]);

  if not Assigned(TWadData.lumpcache[ALump]) then
  begin
    // read the lump in
    //printf ("cache miss on lump %i\n",lump);
    TZoneRoutines.Z_Malloc(W_LumpLength(ALump), ATag, @TWadData.lumpcache[ALump]);
    W_ReadLump(ALump, TWadData.lumpcache[ALump]);
  end
  else
  begin
    //printf ("cache hit on lump %i\n",lump);
    TZoneRoutines.Z_ChangeTag(TWadData.lumpcache[ALump], ATag);
  end;

  result := TWadData.lumpcache[ALump];
end;

//==============================================================================
//
// W_CacheLumpName
//
//==============================================================================
class function TWadRoutines.W_CacheLumpName(const AName: string; const ATag: integer; const AFlags: Cardinal = $0): pointer;
begin
  result := W_CacheLumpNum(W_GetNumForName(AName, AFlags), ATag);
end;

//==============================================================================
//
// W_TextLumpNum
//
//==============================================================================
class function TWadRoutines.W_TextLumpNum(const ALump: integer): string;
var
  LP: PByteArray;
begin
  if ALump < 0 then
  begin
    result := '';
    exit;
  end;

  LP := W_CacheLumpNum(ALump, PU_STATIC);
  // one character per byte, a #0 is a space (TWadLumpText of Framework\Formati\Wad)
  result := TWadLumpText.FromBuffer(LP, W_LumpLength(ALump));

  TZoneRoutines.Z_Free(LP);
end;

//==============================================================================
//
// W_TextLumpName
//
//==============================================================================
class function TWadRoutines.W_TextLumpName(const AName: string): string;
begin
  result := W_TextLumpNum(W_GetNumForName(AName));
end;

end.
