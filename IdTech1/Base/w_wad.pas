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

{$I Doom32.inc}

unit w_wad;

interface

uses
  d_delphi,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Engine.Wad.Intf,
  DelphiDoom.Engine.Wad.Converter.Intf,
  DelphiDoom.Engine.Wad.Aliases.Intf;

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
  wadinfo_t = packed record
    // Should be "IWAD" or "PWAD".
    identification: integer;
    numlumps: integer;
    infotableofs: integer;
  end;

  filelump_t = packed record
    filepos: integer;
    size: integer;
    name: char8_t;
  end;
  Tfilelump_tArray = packed array[0..$FFFF] of filelump_t;
  Pfilelump_tArray = ^Tfilelump_tArray;

//
// WADFILE I/O related stuff.
//
  lumpinfo_t = record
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
  name8_t = record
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
    //==============================================================================
    //
    // char8tostring
    //
    //==============================================================================
    class function char8tostring(src: char8_t): string; static;

    //==============================================================================
    //
    // stringtochar8
    //
    //==============================================================================
    class function stringtochar8(src: string): char8_t; static;

    //==============================================================================
    //
    // W_Configure
    // Gives the unit the WAD services it works on. The composition root calls it
    // before anything else of this unit
    //
    //==============================================================================
    class procedure W_Configure(const AServices: IEngineWadServices); static;

    //==============================================================================
    //
    // W_ConfigureConverter
    // Gives the unit the converter of the data container of the game (Radix:
    // RADIX.DAT, Speed: SPEEDH.JCL); a game whose data are WADs does not call it
    //
    //==============================================================================
    class procedure W_ConfigureConverter(const AConverter: IEngineWadConverter); static;

    //==============================================================================
    //
    // W_ConfigureAliases
    // Gives the unit the other names of the lumps of the game (Radix: the names of
    // RADIX.DAT, longer than 8 characters); a game without them does not call it
    //
    //==============================================================================
    class procedure W_ConfigureAliases(const AAliases: IEngineLumpAliases); static;

    //==============================================================================
    //
    // W_InitMultipleFiles
    //
    //==============================================================================
    class function W_InitMultipleFiles(const filenames: TDStringList): integer; static;

    //==============================================================================
    //
    // W_ShutDown
    //
    //==============================================================================
    class procedure W_ShutDown; static;

    //==============================================================================
    //
    // W_Reload
    //
    //==============================================================================
    class procedure W_Reload; static;

    //==============================================================================
    //
    // W_RuntimeLoad
    //
    //==============================================================================
    class procedure W_RuntimeLoad(fname: string; const origin: integer); static;

    //==============================================================================
    //
    // W_AddPendingWADfromPAK
    //
    //==============================================================================
    class procedure W_AddPendingWADfromPAK(const fname: string); static;

    //==============================================================================
    //
    // W_NumLumps
    //
    //==============================================================================
    class function W_NumLumps: integer; static;

    //==============================================================================
    //
    // W_CheckNumForName
    //
    //==============================================================================
    class function W_CheckNumForName(const name: string; const flags: Cardinal = $0): integer; static;

    //==============================================================================
    //
    // W_CheckNumForName2
    //
    //==============================================================================
    class function W_CheckNumForName2(const name: string; first: integer; last: integer): integer; static;

    //==============================================================================
    //
    // W_CheckFirstNumForName
    //
    //==============================================================================
    class function W_CheckFirstNumForName(const name: string): integer; static;

    //==============================================================================
    //
    // W_GetNumForName
    //
    //==============================================================================
    class function W_GetNumForName(const name: string; const flags: Cardinal = $0): integer; static;

    //==============================================================================
    //
    // W_GetFirstNumForName
    //
    //==============================================================================
    class function W_GetFirstNumForName(const name: string): integer; static;

    //==============================================================================
    //
    // W_GetNameForNum
    //
    //==============================================================================
    class function W_GetNameForNum(const lump: integer): char8_t; static;

    //==============================================================================
    //
    // W_LumpFlags
    // TYPE_* bits of the marker pairs (F_START/F_END, S_START/S_END, ...) around the lump
    //
    //==============================================================================
    class function W_LumpFlags(const lump: integer): Cardinal; static;

    //==============================================================================
    //
    // W_LumpLength
    //
    //==============================================================================
    class function W_LumpLength(const lump: integer): integer; static;

    //==============================================================================
    //
    // W_LumpCRC32
    //
    //==============================================================================
    class function W_LumpCRC32(const lump: integer): string; static;

    //==============================================================================
    //
    // W_ReadLump
    //
    //==============================================================================
    class procedure W_ReadLump(const lump: integer; dest: pointer); static;

    //==============================================================================
    //
    // W_CacheLumpNum
    //
    //==============================================================================
    class function W_CacheLumpNum(const lump: integer; const tag: integer): pointer; static;

    //==============================================================================
    //
    // W_CacheLumpName
    //
    //==============================================================================
    class function W_CacheLumpName(const name: string; const tag: integer; const flags: Cardinal = $0): pointer; static;

    //==============================================================================
    //
    // W_TextLumpNum
    //
    //==============================================================================
    class function W_TextLumpNum(const lump: integer): string; static;

    //==============================================================================
    //
    // W_TextLumpName
    //
    //==============================================================================
    class function W_TextLumpName(const name: string): string; static;

    //==============================================================================
    //
    // ExtractFileBase8
    //
    //==============================================================================
    class procedure ExtractFileBase8(const path: string; var dest: char8_t); static;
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
    class function filelength(handle: TCachedFile): integer; static;
    class procedure ExtractFileBase(const path: string; var dest: string); static;
    class procedure W_SyncLumpInfo; static;
    class function W_CreateWadSource(const aname: string; handle: TDStream; const singlelump: boolean): IWadSource; static;
    class function W_AddFile(var filename: string): TDStream; static;
  end;

//==============================================================================
//
// char8tostring
//
//==============================================================================
class function TWadRoutines.char8tostring(src: char8_t): string;
var
  i: integer;
begin
  result := '';
  i := 0;
  while (i < 8) and (src[i] <> #0) do
  begin
    result := result + src[i];
    inc(i);
  end;
end;

//==============================================================================
//
// stringtochar8
//
//==============================================================================
class function TWadRoutines.stringtochar8(src: string): char8_t;
var
  i: integer;
  len: integer;
begin
  len := length(src);
  if len > 8 then
    I_Error('stringtochar8(): length of %s is > 8', [src]);

  i := 1;
  while (i <= len) do
  begin
    result[i - 1] := AnsiChar(src[i]);
    inc(i);
  end;

  for i := len to 7 do
    result[i] := #0;
end;

//==============================================================================
//
// filelength
//
//==============================================================================
class function TWadLocalRoutines.filelength(handle: TCachedFile): integer;
begin
  try
    result := handle.Size;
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
class procedure TWadLocalRoutines.ExtractFileBase(const path: string; var dest: string);
begin
  // the rule of the base name is TWadFileBase of Framework\Formati\Wad
  try
    dest := TWadFileBase.Extract(path);
  except
    on E: EWadException do
      I_Error('ExtractFileBase(): Filename base of %s >8 chars', [path]);
  end;
end;

//==============================================================================
//
// ExtractFileBase8
//
//==============================================================================
class procedure TWadRoutines.ExtractFileBase8(const path: string; var dest: char8_t);
var
  dst: string;
begin
  dst := char8tostring(dest);
  TWadLocalRoutines.ExtractFileBase(path, dst);
  dest := stringtochar8(dst);
end;

//==============================================================================
//
// W_SyncLumpInfo
// Makes lumpinfo[] again from the directory of the library
//
//==============================================================================
class procedure TWadLocalRoutines.W_SyncLumpInfo;
var
  i: integer;
  count: integer;
  lump_p: Plumpinfo_t;
begin
  count := TWadData.wad_directory.Count;
  if count <> TWadData.lumpinfoalloc then
  begin
    TDelphiRoutines.realloc(pointer(TWadData.lumpinfo), TWadData.lumpinfoalloc * SizeOf(lumpinfo_t), count * SizeOf(lumpinfo_t));
    TWadData.lumpinfoalloc := count;
  end;

  if (TWadData.lumpinfo = nil) and (count > 0) then
    I_Error('W_SyncLumpInfo(): Couldn''t realloc lumpinfo');

  for i := 0 to count - 1 do
  begin
    lump_p := @TWadData.lumpinfo[i];
    lump_p.handle := TWadData.wad_handles[TWadData.wad_directory.LumpSourceIndex(i)];
    lump_p.position := TWadData.wad_directory.LumpOffset(i);
    lump_p.size := TWadData.wad_directory.LumpSize(i);
    lump_p.flags := TWadData.wad_directory.LumpFlags(i);
    lump_p.name := TWadRoutines.stringtochar8(TWadData.wad_directory.LumpName(i));
  end;

  TWadData.numlumps := count;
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
class function TWadLocalRoutines.W_CreateWadSource(const aname: string; handle: TDStream; const singlelump: boolean): IWadSource;
begin
  result := TWadData.wad_services.OpenStream(aname, handle, singlelump);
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
class function TWadLocalRoutines.W_AddFile(var filename: string): TDStream;
var
  header: wadinfo_t;
  handle: TCachedFile;
  ext: string;
  iswad: boolean;
  source: IWadSource;
  base8: char8_t;
  converted: TArray<Byte>;
  memory: TDMemoryStream;
begin
  // open the file and add to directory
  // handle reload indicator.
  if filename[1] = '~' then
  begin
    TWadData.reloadname := Copy(filename, 2, Length(filename) - 1);
    Delete(filename, 1, 1);
    TWadData.reloadlump := TWadData.numlumps;
    TWadData.reloadsource := TWadData.wad_directory.SourceCount;
  end
  else
    TWadData.reloadname := '';

  if not TDelphiRoutines.fexists(filename) then
  begin
    I_Warning('W_AddFile(): File %s does not exist'#13#10, [filename]);
    result := nil;
    exit;
  end;

  if Assigned(TWadData.wad_converter) and
    ((TDelphiRoutines.strupper(TDelphiRoutines.fext(filename)) = '.DAT') or (TDelphiRoutines.strupper(TDelphiRoutines.fext(filename)) = '.JCL')) and
    TWadData.wad_converter.TryConvert(filename, converted) then
  begin
    // the data of the game are not a WAD: the translated lumps are one, in memory
    memory := TDMemoryStream.Create;
    memory.Write(converted[0], Length(converted));
    memory.Seek(0, sFromBeginning);
    result := memory;
    source := W_CreateWadSource(filename, memory, false);
    TDelphiRoutines.printf(' adding %s (%d lump' + TDelphiRoutines.decide(source.Count = 1, '', 's') + ' translated)'#13#10, [filename, source.Count]);
    TWadData.wad_directory.AddSource(source);
    SetLength(TWadData.wad_handles, TWadData.wad_directory.SourceCount);
    TWadData.wad_handles[High(TWadData.wad_handles)] := memory;
    W_SyncLumpInfo;
    exit;
  end;

  try
    handle := TCachedFile.Create(filename, fOpenReadOnly);
  except
    I_Warning('W_AddFile(): couldn''t open %s'#13#10, [filename]);
    result := nil;
    exit;
  end;

  result := handle;

  handle.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;

  ext := TDelphiRoutines.strupper(TDelphiRoutines.fext(filename));

  iswad := false;
  if ext = '.OUT' then
  begin
    // Potential WAD file
    handle.Read(header, SizeOf(header));
    if (header.identification = IWAD) or
       (header.identification = PWAD) or
       (header.identification = DWAD) then
      iswad := true;
    handle.Seek(0, sFromBeginning);
  end;

  if not iswad and (ext <> '.WAD') and (ext <> '.IWAD') and (ext <> '.SWD')
{$IFDEF OPENGL} and (ext <> '.GWA')
{$ENDIF} then
  begin
    // single lump file, named after the file
    TDelphiRoutines.ZeroMemory(@base8, SizeOf(base8));
    TWadRoutines.ExtractFileBase8(filename, base8);
    source := W_CreateWadSource(TWadRoutines.char8tostring(base8) + '.lmp', handle, true);
    TDelphiRoutines.printf(' adding %s'#13#10, [filename]);
  end
  else
  begin
    // WAD file: IWAD, PWAD or the DelphiDoom system DWAD
    try
      source := W_CreateWadSource(filename, handle, false);
    except
      on E: EWadException do
        I_Error('W_AddFile(): Wad file %s doesn''t have IWAD, PWAD or DWAD id, or is damaged: %s'#13#10, [filename, E.Message]);
    end;
    TDelphiRoutines.printf(' adding %s (%d lump' + TDelphiRoutines.decide(source.Count = 1, '', 's') + ')'#13#10, [filename, source.Count]);
  end;

  if TWadData.reloadname <> '' then
    // the file is not kept open: it is opened again whenever a lump is read
    source := TWadData.wad_services.MakeReloadable(filename, source);

  TWadData.wad_directory.AddSource(source);
  SetLength(TWadData.wad_handles, TWadData.wad_directory.SourceCount);
  if TWadData.reloadname <> '' then
  begin
    TWadData.wad_handles[High(TWadData.wad_handles)] := nil;
    handle.Free;
  end
  else
    TWadData.wad_handles[High(TWadData.wad_handles)] := handle;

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
  lumpcount: integer;
  i: integer;
  handle: TCachedFile;
  source: IWadSource;
begin
  if TWadData.reloadname = '' then
    exit;

  if not TDelphiRoutines.fexists(TWadData.reloadname) then
    I_Error('W_Reload(): File %s does not exist'#13#10, [TWadData.reloadname]);

  handle := nil;
  try
    handle := TCachedFile.Create(TWadData.reloadname, fOpenReadOnly);
  except
    handle.Free;
    I_Error('W_Reload(): couldn''t open %s', [TWadData.reloadname]);
  end;

  handle.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;

  try
    source := TWadLocalRoutines.W_CreateWadSource(TWadData.reloadname, handle, false);
    lumpcount := source.Count;
    if lumpcount <> TWadData.wad_directory.Sources[TWadData.reloadsource].Count then
      I_Error('W_Reload(): File %s has %d lumps, it had %d'#13#10,
        [TWadData.reloadname, lumpcount, TWadData.wad_directory.Sources[TWadData.reloadsource].Count]);

    // Flush the lumps that change
    for i := TWadData.reloadlump to TWadData.reloadlump + lumpcount - 1 do
      if TWadData.lumpcache[i] <> nil then
        TZoneRoutines.Z_Free(TWadData.lumpcache[i]);

    TWadData.wad_directory.ReplaceSource(TWadData.reloadsource, TWadData.wad_services.MakeReloadable(TWadData.reloadname, source));
  except
    on E: EWadException do
      I_Error('W_Reload(): %s'#13#10, [E.Message]);
  end;

  // The file is opened again whenever a lump is read
  handle.Free;

  TWadLocalRoutines.W_SyncLumpInfo;
end;

type
  rtlinfo_t = class
    filename: string;
    startlump: integer;
    numlumps: integer;
    sourceindex: integer;
    stream: TDStream;
    constructor Create(const aname: string); virtual;
    destructor Destroy; override;
  end;

//==============================================================================
//
// rtlinfo_t.Create
//
//==============================================================================
constructor rtlinfo_t.Create(const aname: string);
begin
  filename := aname;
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
// W_RuntimeLoad
//
//==============================================================================
class procedure TWadRoutines.W_RuntimeLoad(fname: string; const origin: integer);
var
  lumpcount: integer;
  i: integer;
  handle: TDStream;
  idx: integer;
  rtlinf: rtlinfo_t;
  start, finish: integer;
  oldcache: pointer;
  ioret: integer;
  source: IWadSource;
begin
  TDelphiRoutines.printf('W_RuntimeLoad(): adding %s'#13#10, [fname]);

  TDelphiRoutines.strupperproc(fname);

  if origin = F_ORIGIN_WAD then
    if not TDelphiRoutines.fexists(fname) then
    begin
      I_Warning('W_RuntimeLoad(): File %s does not exist'#13#10, [fname]);
      exit;
    end;

  if TWadData.rtllist = nil then
    TWadData.rtllist := TDStringList.Create;

  handle := nil;
  try
    if origin = F_ORIGIN_WAD then
      handle := TCachedFile.Create(fname, fOpenReadOnly)
    else
      handle := TPakStream.Create(fname, pm_full);
  except
    handle.Free;
    I_Warning('W_RuntimeLoad(): couldn''t open %s'#13#10, [fname]);
    exit;
  end;

  ioret := handle.IOResult;
  if ioret <> 0 then
  begin
    I_Warning('W_RuntimeLoad(): couldn''t open %s, IOResult = %d'#13#10, [fname, ioret]);
    handle.Free;
    exit;
  end;

  handle.OnBeginBusy := TSystemRoutines.I_BeginDiskBusy;

  try
    source := TWadLocalRoutines.W_CreateWadSource(fname, handle, false);
  except
    on E: EWadException do
    begin
      I_Warning('W_RuntimeLoad(): %s is not a valid WAD: %s'#13#10, [fname, E.Message]);
      handle.Free;
      exit;
    end;
  end;
  lumpcount := source.Count;

  idx := TWadData.rtllist.IndexOf(fname);
  if idx < 0 then
  begin
    idx := TWadData.rtllist.Add(fname);
    rtlinf := rtlinfo_t.Create(fname);
    TWadData.rtllist.Objects[idx] := rtlinf;
  end
  else
    rtlinf := TWadData.rtllist.Objects[idx] as rtlinfo_t;

  if (rtlinf.startlump >= 0) and (rtlinf.numlumps = lumpcount) then
  begin
    // The same file again: the lumps keep their numbers
    start := rtlinf.startlump;
    finish := start + lumpcount - 1;
    TWadData.wad_directory.ReplaceSource(rtlinf.sourceindex, source);
    TWadData.wad_handles[rtlinf.sourceindex] := handle;
  end
  else
  begin
    if TWadData.lumpcacherealsize < TWadData.numlumps + lumpcount then
    begin
      oldcache := @TWadData.lumpcache[0];
      TDelphiRoutines.realloc(pointer(TWadData.lumpcache), TWadData.lumpcacherealsize * SizeOf(pointer), (TWadData.numlumps + lumpcount + 1024) * SizeOf(pointer));
      TWadData.lumpcacherealsize := TWadData.numlumps + lumpcount + 1024;

      // The blocks of the zone that are used by the lumps follow the table if it moved
      if @TWadData.lumpcache[0] <> oldcache then
        TZoneRoutines.Z_MoveUsers(oldcache, TWadData.numlumps * SizeOf(pointer), @TWadData.lumpcache[0]);
    end;

    start := TWadData.numlumps;
    finish := start + lumpcount - 1;
    for i := start to finish do
      TWadData.lumpcache[i] := nil;

    rtlinf.startlump := start;
    rtlinf.numlumps := lumpcount;
    rtlinf.sourceindex := TWadData.wad_directory.SourceCount;
    TWadData.wad_directory.AddSource(source);
    SetLength(TWadData.wad_handles, TWadData.wad_directory.SourceCount);
    TWadData.wad_handles[High(TWadData.wad_handles)] := handle;
  end;
  if rtlinf.stream <> nil then
    rtlinf.stream.Free;
  rtlinf.stream := handle;

  // The lumps that were in memory are not the new ones
  for i := start to finish do
    if TWadData.lumpcache[i] <> nil then
      TZoneRoutines.Z_Free(TWadData.lumpcache[i]);

  TWadLocalRoutines.W_SyncLumpInfo;
end;

//==============================================================================
//
// W_AddPendingWADfromPAK
//
//==============================================================================
class procedure TWadRoutines.W_AddPendingWADfromPAK(const fname: string);
begin
  if TWadData.pendingwadsfrompak = nil then
    TWadData.pendingwadsfrompak := TDStringList.Create;
  TWadData.pendingwadsfrompak.Add(fname);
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
class function TWadRoutines.W_InitMultipleFiles(const filenames: TDStringList): integer;
var
  size: integer;
  filename: string;
  i: integer;
begin
  if TWadData.rtllist <> nil then
    TWadData.rtllist := TDStringList.Create;

  if not Assigned(TWadData.wad_services) then
    I_Error('W_InitMultipleFiles(): the WAD services were not configured (W_Configure)');
  TWadData.wad_directory := TWadData.wad_services.CreateDirectory;
  TWadData.wad_finder := TWadData.wad_services.CreateFinder(TWadData.wad_directory);
  TWadData.wad_reader := TWadData.wad_services.CreateReader(TWadData.wad_directory);
  SetLength(TWadData.wad_handles, 0);

  // open all the files, load headers, and count lumps
  TWadData.numlumps := 0;

  for i := 0 to filenames.Count - 1 do
  begin
    filename := filenames[i];
    filenames.Objects[i] := TWadLocalRoutines.W_AddFile(filename);
    filenames[i] := filename;
  end;

  result := TWadData.numlumps;

  if result > 0 then
  begin
    // set up caching
    TWadData.lumpcacherealsize := TWadData.numlumps + 1024;
    size := TWadData.lumpcacherealsize * SizeOf(pointer);
    TWadData.lumpcache := TDelphiRoutines.mallocz(size);

    if TWadData.lumpcache = nil then
      I_Error('W_InitMultipleFiles(): Couldn''t allocate lumpcache');

  end;

  if TWadData.pendingwadsfrompak <> nil then
  begin
    for i := 0 to TWadData.pendingwadsfrompak.Count - 1 do
      W_RuntimeLoad(TWadData.pendingwadsfrompak.Strings[i], F_ORIGIN_PAK);
    TWadData.pendingwadsfrompak.Clear;
  end;
end;

//==============================================================================
//
// W_ShutDown
//
//==============================================================================
class procedure TWadRoutines.W_ShutDown;
var
  i: integer;
begin
  if TWadData.pendingwadsfrompak <> nil then
    TWadData.pendingwadsfrompak.Free;

  TDelphiRoutines.memfree(pointer(TWadData.lumpcache), TWadData.lumpcacherealsize * SizeOf(pointer));
  TDelphiRoutines.memfree(pointer(TWadData.lumpinfo), TWadData.lumpinfoalloc * SizeOf(lumpinfo_t));
  TWadData.lumpinfoalloc := 0;
  TWadData.wad_reader := nil;
  TWadData.wad_finder := nil;
  TWadData.wad_directory := nil;
  SetLength(TWadData.wad_handles, 0);
  if TWadData.rtllist <> nil then
  begin
    for i := 0 to TWadData.rtllist.Count - 1 do
      TWadData.rtllist.Objects[i].Free;
    TWadData.rtllist.Free;
  end;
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
class function TWadRoutines.W_CheckNumForName(const name: string; const flags: Cardinal = $0): integer;
var
  lname: string;
begin
  lname := name;
  // a game can call a lump with another name (Radix: the name of the picture in RADIX.DAT)
  if Assigned(TWadData.wad_aliases) and (Length(lname) > 8) then
  begin
    if TWadData.wad_aliases.TryResolve(name, lname) then
      result := TWadData.wad_finder.CheckNumForName(lname, flags)
    else
      result := -1;
    exit;
  end;

  if Length(lname) > 8 then // JVAL: Original an I_Error ocurred. Now we call I_DevError
  begin
    I_Warning('W_CheckNumForName(): name string has more than 8 characters: %s'#13#10, [name]);
    SetLength(lname, 8);
  end;

  // the last lump with the name takes precedence (case insensitive)
  result := TWadData.wad_finder.CheckNumForName(lname, flags);
  if (result = -1) and Assigned(TWadData.wad_aliases) then
    if TWadData.wad_aliases.TryResolve(name, lname) then
      result := TWadData.wad_finder.CheckNumForName(lname, flags);
end;

//==============================================================================
//
// W_CheckFirstNumForName
//
//==============================================================================
class function TWadRoutines.W_CheckFirstNumForName(const name: string): integer;
var
  lname: string;
begin
  lname := name;
  if Length(lname) > 8 then // JVAL: Original an I_Error ocurred. Now we call I_DevError
  begin
    I_DevError('W_CheckNumForName(): name string has more than 8 characters: %s'#13#10, [name]);
    SetLength(lname, 8);
  end;

  result := TWadData.wad_finder.CheckFirstNumForName(lname);
end;

//==============================================================================
//
// W_CheckNumForName2
//
//==============================================================================
class function TWadRoutines.W_CheckNumForName2(const name: string; first: integer; last: integer): integer;
var
  lname: string;
begin
  lname := name;
  if Length(lname) > 8 then // JVAL: Original an I_Error ocurred. Now we call I_DevError
  begin
    I_DevError('W_CheckNumForName(): name string has more than 8 characters: %s'#13#10, [name]);
    SetLength(lname, 8);
  end;

  result := TWadData.wad_finder.CheckNumForNameInRange(lname, first, last);
end;

//==============================================================================
//
// W_GetNumForName
// Calls W_CheckNumForName, but bombs out if not found.
//
//==============================================================================
class function TWadRoutines.W_GetNumForName(const name: string; const flags: Cardinal = $0): integer;
begin
  result := W_CheckNumForName(name, flags);
  if result = -1 then
    I_Error('W_GetNumForName(): %s not found!', [name]);
end;

//==============================================================================
//
// W_GetFirstNumForName
//
//==============================================================================
class function TWadRoutines.W_GetFirstNumForName(const name: string): integer;
begin
  result := W_CheckFirstNumForName(name);
  if result = -1 then
    I_Error('W_GetNumForName(): %s not found!', [name]);
end;

//==============================================================================
//
// W_GetNameForNum
//
//==============================================================================
class function TWadRoutines.W_GetNameForNum(const lump: integer): char8_t;
begin
  result := TWadData.lumpinfo[lump].name;
end;

//==============================================================================
//
// W_LumpFlags
//
//==============================================================================
class function TWadRoutines.W_LumpFlags(const lump: integer): Cardinal;
begin
  if (lump < 0) or (lump >= TWadData.numlumps) then
    I_Error('W_LumpFlags(): %d is not a lump (numlumps = %d)', [lump, TWadData.numlumps]);

  result := TWadData.lumpinfo[lump].flags;
end;

//==============================================================================
//
// W_LumpLength
//
//==============================================================================
class function TWadRoutines.W_LumpLength(const lump: integer): integer;
begin
  if lump >= TWadData.numlumps then
    I_Error('W_LumpLength(): %d >= numlumps', [lump]);

  result := TWadData.lumpinfo[lump].size;
end;

//==============================================================================
//
// W_LumpCRC32
// The CRC-32 of the bytes of a lump (TCrc32 of Framework\Matematica\MathCore) in 8 hexadecimal
// digits in lower case; 'DEADDEAD' if lump < 0 (the old GetLumpCRC32 of m_crc32)
//
//==============================================================================
class function TWadRoutines.W_LumpCRC32(const lump: integer): string;
var
  data: pointer;
begin
  if lump < 0 then
  begin
    result := 'DEADDEAD';
    exit;
  end;
  data := W_CacheLumpNum(lump, PU_STATIC);
  result := TCrc32.ToHex(TCrc32.Calculate(data^, W_LumpLength(lump)));
  TZoneRoutines.Z_ChangeTag(data, PU_CACHE);
end;

//==============================================================================
//
// W_ReadLump
// Loads the lump into the given buffer,
//  which must be >= W_LumpLength().
//
//==============================================================================
class procedure TWadRoutines.W_ReadLump(const lump: integer; dest: pointer);
begin
  if lump >= TWadData.numlumps then
    I_Error('W_ReadLump(): %d >= numlumps', [lump]);

  // straight from the source of the lump into dest: the library checks that the lump is in the file
  try
    TWadData.wad_reader.ReadLumpInto(lump, dest);
  except
    on E: EWadException do
      I_Error('W_ReadLump(): lump %d: %s', [lump, E.Message]);
  end;
end;

//==============================================================================
//
// W_CacheLumpNum
//
//==============================================================================
class function TWadRoutines.W_CacheLumpNum(const lump: integer; const tag: integer): pointer;
begin
  if lump >= TWadData.numlumps then
    I_Error('W_CacheLumpNum(): lump = %d, >= numlumps', [lump]);

  if lump < 0 then
    I_Error('W_CacheLumpNum(): lump = %d, < 0', [lump]);

  if TWadData.lumpcache[lump] = nil then
  begin
    // read the lump in
    //printf ("cache miss on lump %i\n",lump);
    TZoneRoutines.Z_Malloc(W_LumpLength(lump), tag, @TWadData.lumpcache[lump]);
    W_ReadLump(lump, TWadData.lumpcache[lump]);
  end
  else
  begin
    //printf ("cache hit on lump %i\n",lump);
    TZoneRoutines.Z_ChangeTag(TWadData.lumpcache[lump], tag);
  end;

  result := TWadData.lumpcache[lump];
end;

//==============================================================================
//
// W_CacheLumpName
//
//==============================================================================
class function TWadRoutines.W_CacheLumpName(const name: string; const tag: integer; const flags: Cardinal = $0): pointer;
begin
  result := W_CacheLumpNum(W_GetNumForName(name, flags), tag);
end;

//==============================================================================
//
// W_TextLumpNum
//
//==============================================================================
class function TWadRoutines.W_TextLumpNum(const lump: integer): string;
var
  p: PByteArray;
begin
  if lump < 0 then
  begin
    result := '';
    exit;
  end;

  p := W_CacheLumpNum(lump, PU_STATIC);
  // one character per byte, a #0 is a space (TWadLumpText of Framework\Formati\Wad)
  result := TWadLumpText.FromBuffer(p, W_LumpLength(lump));

  TZoneRoutines.Z_Free(p);
end;

//==============================================================================
//
// W_TextLumpName
//
//==============================================================================
class function TWadRoutines.W_TextLumpName(const name: string): string;
begin
  result := W_TextLumpNum(W_GetNumForName(name));
end;

end.
