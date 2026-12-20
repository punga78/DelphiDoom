{******************************************************************************}
{                                                                              }
{  DelphiDoom: common code of the test suites - a memory manager that makes a  }
{  read of freed memory an access violation                                    }
{                                                                              }
{  While it is on, every block has pages of its own in a reserved region and   }
{  FreeMem decommits them: a dangling reference faults at its first read       }
{  instead of reading what the heap put there later. The pages of a freed      }
{  block are given again only when the allocation cursor, which moves forward  }
{  and wraps round the region, comes back to them. GetMem fills the block      }
{  with a pattern instead of the zeros of fresh pages, so a read of memory     }
{  never written gives a value that differs from one pattern to another.       }
{                                                                              }
{  Use: first unit in the uses of the test project (before any allocation).    }
{  Off by default: the hook only checks the address of the freed block. On     }
{  for the whole run with the environment variable                             }
{  DELPHIDOOM_GUARDED_MEMORY=1 (DELPHIDOOM_GUARDED_FILL=<two hex digits>       }
{  chooses the pattern, A5 by default); on for a part of a test with           }
{  TGuardedMemory.Enable and Disable.                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Shared.GuardedMemory;

{$I DelphiDoom.Tests.inc}

interface

type
  /// <summary>
  ///   Turns the guarded allocation on and off. Off, the memory manager of the RTL does the work; on, the blocks
  ///   come from the region, a read after FreeMem is an access violation and a new block is full of the pattern.
  ///   Safe for more threads (a spin lock around the region).
  /// </summary>
  TGuardedMemory = class
  public
    /// <summary>The blocks allocated from now on are guarded (reserves the region if needed)</summary>
    class procedure Enable; static;
    /// <summary>The blocks allocated from now on come from the memory manager of the RTL</summary>
    class procedure Disable; static;
    /// <summary>True if the region is reserved (reserves it if needed): the guard works</summary>
    class function Available: Boolean; static;
    /// <summary>True if the blocks allocated now are guarded</summary>
    class function Enabled: Boolean; static;
    /// <summary>Blocks given from the region since the start</summary>
    class function GuardedCount: Int64; static;
    /// <summary>Blocks asked while on and given by the RTL because the region was full: not guarded</summary>
    class function FallbackCount: Int64; static;
  end;

implementation

uses
  Winapi.Windows;

const
  SEnvironmentVariable = 'DELPHIDOOM_GUARDED_MEMORY';
  SFillVariable = 'DELPHIDOOM_GUARDED_FILL';
  SReportPrefix = 'guarded memory: ';
  PAGE_SIZE = 4096;
  // the size of the block before the pointer given out: keeps the 16 byte alignment of the RTL
  HEADER_SIZE = 16;
  DEFAULT_FILL = $A5;
{$IFDEF CPUX64}
  // address space only: the pages are committed while their block lives
  LARGEST_REGION = NativeUInt(32) * 1024 * 1024 * 1024;
{$ELSE}
  LARGEST_REGION = 512 * 1024 * 1024;
{$ENDIF}
  // a fragmented 32 bit address space may not have the largest: the reservation halves down to this
  SMALLEST_REGION = 16 * 1024 * 1024;
  // a full region is searched again after 1/16 of its pages have been freed
  FULL_RETRY_FRACTION = 16;
  PAGE_FREE = 0;
  PAGE_USED = 1;

var
  GPrevious: TMemoryManagerEx;
  GRegion: PByte;
  GRegionSize: NativeUInt;
  GPageCount: NativeUInt;
  // one byte for each page of the region: PAGE_FREE or PAGE_USED
  GPageStates: PByte;
  GCursor: NativeUInt;
  // the pages freed since the start, their number when a block last did not fit, and the size in pages of the
  // smallest block that did not fit (0: none)
  GFreedPages: NativeUInt;
  GFullMark: NativeUInt;
  GFullPages: NativeUInt;
  GEnabled: Boolean;
  GFill: Byte;
  GFromEnvironment: Boolean;
  GLock: Integer;
  GGuardedCount: Int64;
  GFallbackCount: Int64;

procedure Lock;
begin
  while AtomicCmpExchange(GLock, 1, 0) <> 0 do
    SwitchToThread;
end;

procedure Unlock;
begin
  AtomicExchange(GLock, 0);
end;

function InRegion(const APointer: Pointer): Boolean;
begin
  Result := Assigned(GRegion) and (NativeUInt(APointer) >= NativeUInt(GRegion)) and
    (NativeUInt(APointer) < NativeUInt(GRegion) + GRegionSize);
end;

function BlockSize(const APointer: Pointer): NativeInt;
begin
  Result := PNativeInt(PByte(APointer) - HEADER_SIZE)^;
end;

function PagesOf(const ASize: NativeInt): NativeUInt;
begin
  Result := (NativeUInt(ASize) + HEADER_SIZE + PAGE_SIZE - 1) div PAGE_SIZE;
end;

// called under the lock; VirtualAlloc does not use the memory manager
function ReserveRegion: Boolean;
var
  LSize: NativeUInt;
  LStates: Pointer;
begin
  if Assigned(GRegion) then
    Exit(True);
  LSize := LARGEST_REGION;
  while LSize >= SMALLEST_REGION do
  begin
    LStates := VirtualAlloc(nil, LSize div PAGE_SIZE, MEM_RESERVE or MEM_COMMIT, PAGE_READWRITE);
    if Assigned(LStates) then
    begin
      GRegion := VirtualAlloc(nil, LSize, MEM_RESERVE, PAGE_NOACCESS);
      if Assigned(GRegion) then
      begin
        GPageStates := LStates;
        GPageCount := LSize div PAGE_SIZE;
        GRegionSize := LSize;
        Exit(True);
      end;
      VirtualFree(LStates, 0, MEM_RELEASE);
    end;
    LSize := LSize div 2;
  end;
  Result := False;
end;

// the first used page in [AFirst, AFirst + ACount), or AFirst + ACount if they are all free
function FirstUsedPage(const AFirst, ACount: NativeUInt): NativeUInt;
begin
  Result := AFirst;
  while (Result < AFirst + ACount) and (GPageStates[Result] = PAGE_FREE) do
    Inc(Result);
end;

// the first page of a free run of APages from the cursor on, going round once; False if there is none
function FindFreeRun(const APages: NativeUInt; out AFirst: NativeUInt): Boolean;
var
  LScanned: NativeUInt;
  LUsed: NativeUInt;
begin
  AFirst := GCursor;
  LScanned := 0;
  while LScanned < GPageCount do
  begin
    if AFirst + APages > GPageCount then
    begin
      Inc(LScanned, GPageCount - AFirst);
      AFirst := 0;
      Continue;
    end;
    LUsed := FirstUsedPage(AFirst, APages);
    if LUsed = AFirst + APages then
      Exit(True);
    Inc(LScanned, LUsed - AFirst + 1);
    AFirst := LUsed + 1;
  end;
  Result := False;
end;

// nil when the region is full: the caller falls back to the memory manager of the RTL
function GuardedGetMem(const ASize: NativeInt): Pointer;
var
  LPages: NativeUInt;
  LFirst: NativeUInt;
  LBase: Pointer;
begin
  Result := nil;
  LPages := PagesOf(ASize);
  if LPages > GPageCount then
    Exit;
  // a block as large as one that did not fit is searched again only when enough pages came back: a search in a
  // full region is a scan of all of it, at every allocation
  if (GFullPages > 0) and (LPages >= GFullPages) and
    (GFreedPages - GFullMark < GPageCount div FULL_RETRY_FRACTION) then
    Exit;
  if not FindFreeRun(LPages, LFirst) then
  begin
    if (GFullPages = 0) or (LPages < GFullPages) then
      GFullPages := LPages;
    GFullMark := GFreedPages;
    Exit;
  end;
  if LPages >= GFullPages then
    GFullPages := 0;
  LBase := VirtualAlloc(GRegion + LFirst * PAGE_SIZE, LPages * PAGE_SIZE, MEM_COMMIT, PAGE_READWRITE);
  if not Assigned(LBase) then
    Exit;
  FillChar(GPageStates[LFirst], NativeInt(LPages), PAGE_USED);
  GCursor := LFirst + LPages;
  PNativeInt(LBase)^ := ASize;
  Result := PByte(LBase) + HEADER_SIZE;
end;

procedure GuardedFreeMem(const APointer: Pointer);
var
  LBase: PByte;
  LPages: NativeUInt;
begin
  // a block freed twice has no header any more: the read of its size is the access violation
  LBase := PByte(APointer) - HEADER_SIZE;
  LPages := PagesOf(BlockSize(APointer));
  VirtualFree(LBase, LPages * PAGE_SIZE, MEM_DECOMMIT);
  Inc(GFreedPages, LPages);
  FillChar(GPageStates[NativeUInt(LBase - GRegion) div PAGE_SIZE], NativeInt(LPages), PAGE_FREE);
end;

function HookGetMem(ASize: NativeInt): Pointer;
begin
  if not GEnabled then
    Exit(GPrevious.GetMem(ASize));
  Lock;
  try
    Result := GuardedGetMem(ASize);
    if Assigned(Result) then
      Inc(GGuardedCount)
    else
      Inc(GFallbackCount);
  finally
    Unlock;
  end;
  if Assigned(Result) then
    FillChar(Result^, ASize, GFill)
  else
    Result := GPrevious.GetMem(ASize);
end;

function HookFreeMem(APointer: Pointer): Integer;
begin
  if not InRegion(APointer) then
    Exit(GPrevious.FreeMem(APointer));
  Lock;
  try
    GuardedFreeMem(APointer);
  finally
    Unlock;
  end;
  Result := 0;
end;

function HookReallocMem(APointer: Pointer; ASize: NativeInt): Pointer;
var
  LCopy: NativeInt;
begin
  if not InRegion(APointer) then
    Exit(GPrevious.ReallocMem(APointer, ASize));
  // a guarded block always moves: the old pages fault like a freed block, the new tail has the pattern
  Result := HookGetMem(ASize);
  if not Assigned(Result) then
    Exit;
  LCopy := BlockSize(APointer);
  if LCopy > ASize then
    LCopy := ASize;
  Move(APointer^, Result^, LCopy);
  HookFreeMem(APointer);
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
  GEnabled := Available;
end;

class procedure TGuardedMemory.Disable;
begin
  GEnabled := False;
end;

class function TGuardedMemory.Available: Boolean;
begin
  Lock;
  try
    Result := ReserveRegion;
  finally
    Unlock;
  end;
end;

class function TGuardedMemory.Enabled: Boolean;
begin
  Result := GEnabled;
end;

class function TGuardedMemory.GuardedCount: Int64;
begin
  Result := GGuardedCount;
end;

class function TGuardedMemory.FallbackCount: Int64;
begin
  Result := GFallbackCount;
end;

// the value of an environment variable without the memory manager: a buffer on the stack, '' if missing or long
function ReadVariable(const AName: PChar; out AValue: ShortString): Boolean;
var
  LBuffer: array [0..15] of WideChar;
  LLength: DWORD;
  LIndex: Integer;
begin
  AValue := '';
  LLength := GetEnvironmentVariableW(AName, LBuffer, Length(LBuffer));
  Result := (LLength > 0) and (LLength < DWORD(Length(LBuffer)));
  if not Result then
    Exit;
  for LIndex := 0 to Integer(LLength) - 1 do
    AValue := AValue + AnsiChar(Ord(LBuffer[LIndex]) and $FF);
end;

function HexDigit(const ACharacter: AnsiChar; out AValue: Byte): Boolean;
begin
  Result := True;
  case ACharacter of
    '0'..'9':
      AValue := Ord(ACharacter) - Ord('0');
    'A'..'F':
      AValue := Ord(ACharacter) - Ord('A') + 10;
    'a'..'f':
      AValue := Ord(ACharacter) - Ord('a') + 10;
  else
    Result := False;
  end;
end;

function ReadFill: Byte;
var
  LValue: ShortString;
  LHigh: Byte;
  LLow: Byte;
begin
  Result := DEFAULT_FILL;
  if ReadVariable(SFillVariable, LValue) and (Length(LValue) = 2) and HexDigit(LValue[1], LHigh) and
    HexDigit(LValue[2], LLow) then
    Result := LHigh * 16 + LLow;
end;

function ReadSwitch: Boolean;
var
  LValue: ShortString;
begin
  Result := ReadVariable(SEnvironmentVariable, LValue) and (LValue <> '0');
end;

procedure WriteError(const AText: AnsiString);
var
  LWritten: DWORD;
begin
  WriteFile(GetStdHandle(STD_ERROR_HANDLE), PAnsiChar(AText)^, Length(AText), LWritten, nil);
end;

// on stderr at the end of a run with the variable: a run with blocks from the RTL did not guard them all
procedure Report;
var
  LGuarded: ShortString;
  LFallback: ShortString;
  LFill: ShortString;
  LRegion: ShortString;
begin
  Str(GGuardedCount, LGuarded);
  Str(GFallbackCount, LFallback);
  Str(GFill, LFill);
  Str(GRegionSize div (1024 * 1024), LRegion);
  WriteError(#13#10 + AnsiString(SReportPrefix) + AnsiString(LGuarded) + ' blocks guarded, ' + AnsiString(LFallback) +
    ' from the RTL (region full), fill ' + AnsiString(LFill) + ', region ' + AnsiString(LRegion) + ' MiB' + #13#10);
end;

procedure Install;
var
  LHooks: TMemoryManagerEx;
begin
  GFill := ReadFill;
  GFromEnvironment := ReadSwitch;
  GetMemoryManager(GPrevious);
  LHooks := GPrevious;
  LHooks.GetMem := HookGetMem;
  LHooks.FreeMem := HookFreeMem;
  LHooks.ReallocMem := HookReallocMem;
  LHooks.AllocMem := HookAllocMem;
  SetMemoryManager(LHooks);
  if GFromEnvironment then
    TGuardedMemory.Enable;
end;

initialization
  Install;

finalization
  // the hook stays: the blocks of the region freed by the units finalized after this one come back here
  if GFromEnvironment then
    Report;

end.
