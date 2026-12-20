{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - a memory manager that makes a  }
{  read of freed memory an access violation                                    }
{                                                                              }
{  While it is on, every block has pages of its own in a reserved region and   }
{  FreeMem decommits them, never to give them again: a dangling reference      }
{  faults at its first read instead of reading what the heap put there later.  }
{  It is installed by the initialization of this unit (first in the uses of    }
{  the project, before any allocation) and stays installed: the blocks of the  }
{  region go back to it, the others to the memory manager of the RTL.          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.GuardedMemory;

{$I DelphiDoom.Models.inc}

interface

type
  /// <summary>
  ///   Turns the guarded allocation on and off. Off, the memory manager of the RTL does the work; on, the blocks
  ///   come from the region and a read after FreeMem is an access violation. Only for the thread of the tests.
  /// </summary>
  TGuardedMemory = class
  public
    /// <summary>The blocks allocated from now on are guarded</summary>
    class procedure Enable; static;
    /// <summary>The blocks allocated from now on come from the memory manager of the RTL</summary>
    class procedure Disable; static;
    /// <summary>True if the region could be reserved (the guard works)</summary>
    class function Available: Boolean; static;
  end;

implementation

uses
  Winapi.Windows;

const
  // 64 MiB of address space: a page or more for each block of a short parse
  REGION_SIZE = 64 * 1024 * 1024;
  PAGE_SIZE = 4096;
  // the size of the block before the pointer given out: keeps the 16 byte alignment of the RTL
  HEADER_SIZE = 16;

var
  GPrevious: TMemoryManagerEx;
  GRegion: PByte;
  GNext: NativeUInt;
  GEnabled: Boolean;

function InRegion(const APointer: Pointer): Boolean;
begin
  Result := Assigned(GRegion) and (NativeUInt(APointer) >= NativeUInt(GRegion)) and
    (NativeUInt(APointer) < NativeUInt(GRegion) + REGION_SIZE);
end;

function BlockSize(const APointer: Pointer): NativeInt;
begin
  Result := PNativeInt(PByte(APointer) - HEADER_SIZE)^;
end;

// nil when the region is full: the caller falls back to the memory manager of the RTL
function GuardedGetMem(const ASize: NativeInt): Pointer;
var
  LBytes: NativeUInt;
  LBase: Pointer;
begin
  Result := nil;
  LBytes := ((NativeUInt(ASize) + HEADER_SIZE + PAGE_SIZE - 1) div PAGE_SIZE) * PAGE_SIZE;
  if GNext + LBytes > REGION_SIZE then
    Exit;
  LBase := VirtualAlloc(GRegion + GNext, LBytes, MEM_COMMIT, PAGE_READWRITE);
  if not Assigned(LBase) then
    Exit;
  Inc(GNext, LBytes);
  PNativeInt(LBase)^ := ASize;
  Result := PByte(LBase) + HEADER_SIZE;
end;

procedure GuardedFreeMem(const APointer: Pointer);
var
  LBytes: NativeUInt;
begin
  LBytes := ((NativeUInt(BlockSize(APointer)) + HEADER_SIZE + PAGE_SIZE - 1) div PAGE_SIZE) * PAGE_SIZE;
  VirtualFree(PByte(APointer) - HEADER_SIZE, LBytes, MEM_DECOMMIT);
end;

function HookGetMem(ASize: NativeInt): Pointer;
begin
  Result := nil;
  if GEnabled then
    Result := GuardedGetMem(ASize);
  if not Assigned(Result) then
    Result := GPrevious.GetMem(ASize);
end;

function HookFreeMem(APointer: Pointer): Integer;
begin
  if InRegion(APointer) then
  begin
    GuardedFreeMem(APointer);
    Result := 0;
  end
  else
    Result := GPrevious.FreeMem(APointer);
end;

function HookReallocMem(APointer: Pointer; ASize: NativeInt): Pointer;
var
  LCopy: NativeInt;
begin
  if not InRegion(APointer) then
    Exit(GPrevious.ReallocMem(APointer, ASize));
  // a guarded block always moves: the old pages fault like a freed block
  Result := HookGetMem(ASize);
  if not Assigned(Result) then
    Exit;
  LCopy := BlockSize(APointer);
  if LCopy > ASize then
    LCopy := ASize;
  Move(APointer^, Result^, LCopy);
  GuardedFreeMem(APointer);
end;

function HookAllocMem(ASize: NativeInt): Pointer;
begin
  Result := HookGetMem(ASize);
  if Assigned(Result) then
    FillChar(Result^, ASize, 0);
end;

{ TGuardedMemory }

class procedure TGuardedMemory.Enable;
begin
  GEnabled := Assigned(GRegion);
end;

class procedure TGuardedMemory.Disable;
begin
  GEnabled := False;
end;

class function TGuardedMemory.Available: Boolean;
begin
  Result := Assigned(GRegion);
end;

procedure Install;
var
  LHooks: TMemoryManagerEx;
begin
  GRegion := VirtualAlloc(nil, REGION_SIZE, MEM_RESERVE, PAGE_NOACCESS);
  if not Assigned(GRegion) then
    Exit;
  GetMemoryManager(GPrevious);
  LHooks := GPrevious;
  LHooks.GetMem := HookGetMem;
  LHooks.FreeMem := HookFreeMem;
  LHooks.ReallocMem := HookReallocMem;
  LHooks.AllocMem := HookAllocMem;
  SetMemoryManager(LHooks);
end;

initialization
  Install;

end.
