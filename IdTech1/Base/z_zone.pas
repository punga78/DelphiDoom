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
//      Zone Memory Allocation, perhaps NeXT ObjectiveC inspired.
//  Remark: this was the only stuff that, according
//   to John Carmack, might have been useful for
//   Quake.
//  The allocator is the class TZoneAllocator of IdTech1\Zone, given by
//  the composition root (Z_ConfigureZone): the functions here are
//  its facade for the rest of the engine.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit z_zone;

{$I Doom32.inc}

interface

uses
  d_delphi,
  DelphiDoom.Zone.Intf,
  DelphiDoom.Zone.Types;

//
// ZONE MEMORY
// PU - purge tags.
// Tags < 100 are not overwritten until freed.

const
  PU_LOTAG = 1;
  PU_STATIC = ZONE_TAG_STATIC;    // static entire execution time
  PU_SOUND = ZONE_TAG_SOUND;      // static while playing
  PU_MUSIC = ZONE_TAG_MUSIC;      // static while playing
  PU_LEVEL = ZONE_TAG_LEVEL;      // static until level exited
  PU_LEVSPEC = ZONE_TAG_LEVSPEC;  // a special thinker in a level
  PU_CACHE = ZONE_TAG_CACHE;
  PU_HITAG = 101;

//==============================================================================
//
// Z_ConfigureZone
// Gives the allocator (the composition root does it, before anything allocates).
//
//==============================================================================
procedure Z_ConfigureZone(const AAllocator: IZoneAllocator);

//==============================================================================
//
// Z_Init
//
//==============================================================================
procedure Z_Init;

//==============================================================================
//
// Z_ShutDown
//
//==============================================================================
procedure Z_ShutDown;

//==============================================================================
//
// Z_Malloc
//
//==============================================================================
function Z_Malloc(ASize: integer; ATag: integer; AUser: pointer): pointer;

//==============================================================================
//
// Z_Malloc2
//
//==============================================================================
function Z_Malloc2(ASize: integer; ATag: integer; AUser: pointer): pointer;

//==============================================================================
//
// Z_Realloc
//
//==============================================================================
function Z_Realloc(APointer: pointer; ASize: integer; ATag: integer; AUser: pointer): pointer;

//==============================================================================
//
// Z_Free
//
//==============================================================================
procedure Z_Free(APointer: pointer);

//==============================================================================
//
// Z_Size
//
//==============================================================================
function Z_Size(APointer: pointer): integer;

//==============================================================================
//
// Z_FreeTags
//
//==============================================================================
function Z_FreeTags(ALowTag: integer; AHighTag: integer): boolean;

//==============================================================================
//
// Z_MoveUsers
// A table of user pointers has been moved: the blocks follow it.
//
//==============================================================================
procedure Z_MoveUsers(AOldStart: pointer; AByteCount: integer; ANewStart: pointer);

//==============================================================================
//
// Z_DumpHeap
//
//==============================================================================
procedure Z_DumpHeap(ALowTag: integer; AHighTag: integer);

//==============================================================================
//
// Z_FileDumpHeapf
//
//==============================================================================
procedure Z_FileDumpHeapf(var AFile: file);

//==============================================================================
//
// Z_FileDumpHeap
//
//==============================================================================
procedure Z_FileDumpHeap(const AFileName: string);

//==============================================================================
//
// Z_CheckMemory
//
//==============================================================================
procedure Z_CheckMemory;

//==============================================================================
//
// Z_CheckHeap
//
//==============================================================================
procedure Z_CheckHeap;

//==============================================================================
//
// Z_ChangeTag
//
//==============================================================================
procedure Z_ChangeTag(APointer: pointer; ATag: integer);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TZoneRoutines = class sealed
  strict private
    class procedure Z_NotConfigured; static;
    class procedure Z_CmdZoneMem; static;
    class procedure Z_CmdMem; static;
    class procedure Z_CmdZoneMemDump(const AParm1, AParm2: string); static;

  public
    /// <summary>Gives the allocator (composition root)</summary>
    class procedure Z_ConfigureZone(const AAllocator: IZoneAllocator); static;

    /// <summary>Registers the console commands of the zone</summary>
    class procedure Z_Init; static;

    /// <summary>Releases the allocator</summary>
    class procedure Z_ShutDown; static;

    /// <summary>Allocates a block with a purge tag</summary>
    class function Z_Malloc(ASize: integer; ATag: integer; AUser: pointer): pointer; static;

    /// <summary>The same as Z_Malloc</summary>
    class function Z_Malloc2(ASize: integer; ATag: integer; AUser: pointer): pointer; static;

    /// <summary>Changes the size of a block</summary>
    class function Z_Realloc(APointer: pointer; ASize: integer; ATag: integer; AUser: pointer): pointer; static;

    /// <summary>Frees a block</summary>
    class procedure Z_Free(APointer: pointer); static;

    /// <summary>Size of a block</summary>
    class function Z_Size(APointer: pointer): integer; static;

    /// <summary>Frees the blocks with a tag in the range</summary>
    class function Z_FreeTags(ALowTag: integer; AHighTag: integer): boolean; static;

    /// <summary>A table of user pointers has been moved: the blocks follow it</summary>
    class procedure Z_MoveUsers(AOldStart: pointer; AByteCount: integer; ANewStart: pointer); static;

    /// <summary>Prints the blocks with a tag in the range</summary>
    class procedure Z_DumpHeap(ALowTag: integer; AHighTag: integer); static;

    /// <summary>Writes all the blocks to an open file</summary>
    class procedure Z_FileDumpHeapf(var AFile: file); static;

    /// <summary>Writes all the blocks to a new file</summary>
    class procedure Z_FileDumpHeap(const AFileName: string); static;

    /// <summary>Checks the owners of the blocks</summary>
    class procedure Z_CheckMemory; static;

    /// <summary>Checks the heap</summary>
    class procedure Z_CheckHeap; static;

    /// <summary>Changes the purge tag of a block</summary>
    class procedure Z_ChangeTag(APointer: pointer; ATag: integer); static;
  end;

implementation

uses
  c_cmds,
  i_system;

var
  // given by the composition root (Z_ConfigureZone)
  zone_allocator: IZoneAllocator = nil;

procedure Z_ConfigureZone(const AAllocator: IZoneAllocator);
begin
  TZoneRoutines.Z_ConfigureZone(AAllocator);
end;

procedure Z_Init;
begin
  TZoneRoutines.Z_Init;
end;

procedure Z_ShutDown;
begin
  TZoneRoutines.Z_ShutDown;
end;

function Z_Malloc(ASize: integer; ATag: integer; AUser: pointer): pointer;
begin
  Result := TZoneRoutines.Z_Malloc(ASize, ATag, AUser);
end;

function Z_Malloc2(ASize: integer; ATag: integer; AUser: pointer): pointer;
begin
  Result := TZoneRoutines.Z_Malloc2(ASize, ATag, AUser);
end;

function Z_Realloc(APointer: pointer; ASize: integer; ATag: integer; AUser: pointer): pointer;
begin
  Result := TZoneRoutines.Z_Realloc(APointer, ASize, ATag, AUser);
end;

procedure Z_Free(APointer: pointer);
begin
  TZoneRoutines.Z_Free(APointer);
end;

function Z_Size(APointer: pointer): integer;
begin
  Result := TZoneRoutines.Z_Size(APointer);
end;

function Z_FreeTags(ALowTag: integer; AHighTag: integer): boolean;
begin
  Result := TZoneRoutines.Z_FreeTags(ALowTag, AHighTag);
end;

procedure Z_MoveUsers(AOldStart: pointer; AByteCount: integer; ANewStart: pointer);
begin
  TZoneRoutines.Z_MoveUsers(AOldStart, AByteCount, ANewStart);
end;

procedure Z_DumpHeap(ALowTag: integer; AHighTag: integer);
begin
  TZoneRoutines.Z_DumpHeap(ALowTag, AHighTag);
end;

procedure Z_FileDumpHeapf(var AFile: file);
begin
  TZoneRoutines.Z_FileDumpHeapf(AFile);
end;

procedure Z_FileDumpHeap(const AFileName: string);
begin
  TZoneRoutines.Z_FileDumpHeap(AFileName);
end;

procedure Z_CheckMemory;
begin
  TZoneRoutines.Z_CheckMemory;
end;

procedure Z_CheckHeap;
begin
  TZoneRoutines.Z_CheckHeap;
end;

procedure Z_ChangeTag(APointer: pointer; ATag: integer);
begin
  TZoneRoutines.Z_ChangeTag(APointer, ATag);
end;

//==============================================================================
//
// Z_NotConfigured
//
//==============================================================================
class procedure TZoneRoutines.Z_NotConfigured;
begin
  I_Error('Z_ConfigureZone(): the zone allocator was not given');
end;

//==============================================================================
//
// Z_ConfigureZone
//
//==============================================================================
class procedure TZoneRoutines.Z_ConfigureZone(const AAllocator: IZoneAllocator);
begin
  zone_allocator := AAllocator;
end;

//==============================================================================
//
// Z_CmdZoneMem
//
//==============================================================================
class procedure TZoneRoutines.Z_CmdZoneMem;
var
  LStatistics: TZoneStatistics;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  LStatistics := zone_allocator.Statistics;
  printf('%6d      blocks allocated in the zone.'#13#10, [LStatistics.BlockCount]);
  printf('%6d KB memory taken by the zone, headers included.'#13#10, [LStatistics.TotalBytes div 1024]);
  printf('%6d KB zone memory used for static memory allocation.'#13#10,
    [(LStatistics.TotalBytes - LStatistics.PurgableBytes) div 1024]);
  printf('%6d KB zone memory used for cache.'#13#10, [LStatistics.PurgableBytes div 1024]);
end;

//==============================================================================
//
// Z_CmdMem
//
//==============================================================================
class procedure TZoneRoutines.Z_CmdMem;
var
  LImageSize: integer;
begin
  LImageSize := I_GetExeImageSize;
  printf('%6d KB total memory in use.'#13#10, [(memoryusage + LImageSize) div 1024]);
  printf('%6d KB program image size.'#13#10, [LImageSize div 1024]);
{$IFNDEF FPC}
  printf('%6d KB program memory allocation.'#13#10, [TDelphiRoutines.GetAllocMemSize div 1024]);
{$ENDIF}
  printf('%6d KB total memory dynamically allocated.'#13#10, [memoryusage div 1024]);
  printf(#13#10);
  Z_CmdZoneMem;
end;

//==============================================================================
//
// Z_CmdZoneMemDump
//
//==============================================================================
class procedure TZoneRoutines.Z_CmdZoneMemDump(const AParm1, AParm2: string);
var
  LLowTag: integer;
  LHighTag: integer;
begin
  if AParm1 <> '' then
  begin
    LLowTag := atoi(AParm1);
    if AParm2 = '' then
      LHighTag := LLowTag
    else
      LHighTag := atoi(AParm2);
    if LHighTag < LLowTag then
      Z_DumpHeap(LHighTag, LLowTag)
    else
      Z_DumpHeap(LLowTag, LHighTag);
  end
  else
    Z_DumpHeap(PU_LOTAG, PU_HITAG);
end;

//==============================================================================
//
// Z_Init
//
//==============================================================================
class procedure TZoneRoutines.Z_Init;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;

  C_AddCmd('mem', @TZoneRoutines.Z_CmdMem);
  C_AddCmd('zonemem', @TZoneRoutines.Z_CmdZoneMem);
  C_AddCmd('zonedump', @TZoneRoutines.Z_CmdZoneMemDump);
  C_AddCmd('zonefiledump', @TZoneRoutines.Z_FileDumpHeap);
end;

//==============================================================================
//
// Z_ShutDown
//
//==============================================================================
class procedure TZoneRoutines.Z_ShutDown;
begin
  zone_allocator := nil;
end;

//==============================================================================
//
// Z_Free
//
//==============================================================================
class procedure TZoneRoutines.Z_Free(APointer: pointer);
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  try
    zone_allocator.FreeBlock(APointer);
  except
    on E: EZoneException do
      I_Error('Z_Free(): %s', [E.Message]);
  end;
end;

//==============================================================================
//
// Z_Size
//
//==============================================================================
class function TZoneRoutines.Z_Size(APointer: pointer): integer;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  try
    Result := zone_allocator.BlockSize(APointer);
  except
    on E: EZoneException do
    begin
      Result := 0;
      I_Error('Z_Size(): %s', [E.Message]);
    end;
  end;
end;

//==============================================================================
//
// Z_Malloc
// You can pass a NULL user if the tag is < PU_PURGELEVEL.
//
//==============================================================================
class function TZoneRoutines.Z_Malloc(ASize: integer; ATag: integer; AUser: pointer): pointer;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  Result := zone_allocator.Allocate(ASize, ATag, System.PPointer(AUser));
end;

//==============================================================================
//
// Z_Malloc2
//
//==============================================================================
class function TZoneRoutines.Z_Malloc2(ASize: integer; ATag: integer; AUser: pointer): pointer;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  Result := zone_allocator.Allocate(ASize, ATag, System.PPointer(AUser));
end;

//==============================================================================
//
// Z_Realloc
//
//==============================================================================
class function TZoneRoutines.Z_Realloc(APointer: pointer; ASize: integer; ATag: integer;
  AUser: pointer): pointer;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  try
    Result := zone_allocator.Reallocate(APointer, ASize, ATag, System.PPointer(AUser));
  except
    on E: EZoneException do
    begin
      Result := nil;
      I_Error('Z_Realloc(): %s', [E.Message]);
    end;
  end;
end;

//==============================================================================
//
// Z_FreeTags
//
//==============================================================================
class function TZoneRoutines.Z_FreeTags(ALowTag: integer; AHighTag: integer): boolean;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  zone_allocator.FreeTags(ALowTag, AHighTag);
  Result := True;
end;

//==============================================================================
//
// Z_MoveUsers
//
//==============================================================================
class procedure TZoneRoutines.Z_MoveUsers(AOldStart: pointer; AByteCount: integer; ANewStart: pointer);
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  zone_allocator.MoveUsers(AOldStart, AByteCount, ANewStart);
end;

//==============================================================================
//
// Z_DumpHeap
//
//==============================================================================
class procedure TZoneRoutines.Z_DumpHeap(ALowTag: integer; AHighTag: integer);
var
  LLines: TArray<string>;
  LIndex: integer;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  LLines := zone_allocator.Describe(ALowTag, AHighTag);
  for LIndex := 0 to Length(LLines) - 1 do
    printf('%s'#13#10, [LLines[LIndex]]);
end;

//==============================================================================
//
// Z_FileDumpHeapf
//
//==============================================================================
class procedure TZoneRoutines.Z_FileDumpHeapf(var AFile: file);
var
  LLines: TArray<string>;
  LIndex: integer;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  LLines := zone_allocator.Describe(Low(integer), High(integer));
  for LIndex := 0 to Length(LLines) - 1 do
    fprintf(AFile, '%s'#13#10, [LLines[LIndex]]);
end;

//==============================================================================
//
// Z_FileDumpHeap
//
//==============================================================================
class procedure TZoneRoutines.Z_FileDumpHeap(const AFileName: string);
var
  LFile: file;
begin
  if AFileName = '' then
  begin
    printf('Please specify the filename to dump the Zone Heap'#13#10);
    Exit;
  end;

  if fopen(LFile, AFileName, fCreate) then
  begin
    Z_FileDumpHeapf(LFile);
    close(LFile);
  end
  else
    I_Warning('Z_FileDumpHeap(): Can not create output file: %s'#13#10, [AFileName]);
end;

//==============================================================================
//
// Z_CheckMemory
//
//==============================================================================
class procedure TZoneRoutines.Z_CheckMemory;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  try
    zone_allocator.CheckUsers;
  except
    on E: EZoneException do
      I_Error('Z_CheckMemory(): %s', [E.Message]);
  end;
end;

//==============================================================================
//
// Z_CheckHeap
//
//==============================================================================
class procedure TZoneRoutines.Z_CheckHeap;
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  try
    zone_allocator.CheckHeap;
  except
    on E: EZoneException do
      I_Error('Z_CheckHeap(): %s', [E.Message]);
  end;
end;

//==============================================================================
//
// Z_ChangeTag
//
//==============================================================================
class procedure TZoneRoutines.Z_ChangeTag(APointer: pointer; ATag: integer);
begin
  if not Assigned(zone_allocator) then
    Z_NotConfigured;
  try
    zone_allocator.ChangeTag(APointer, ATag);
  except
    on E: EZoneException do
      I_Error('Z_ChangeTag(): %s', [E.Message]);
  end;
end;

end.
