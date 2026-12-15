{******************************************************************************}
{                                                                              }
{  DelphiDoom: war program - the return addresses on the stack when an        }
{  exception is raised                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.App.StackCapture;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   Keeps, for every exception, the words of the stack that look like return addresses into the code of the
  ///   executable (the word points just after a CALL instruction), read when the exception is raised (issue #253:
  ///   Warcraft32 wrote only the message). It is not a real stack walk (the Release build has no stack frames): some
  ///   addresses can be leftovers of older calls, but the real callers are all there, the nearest first. Install hooks
  ///   the three procedures of Exception; without Install nothing changes. The same scan as
  ///   Games\OpenXcom\DelphiDoom.Xcom.StackScan, which belongs to the program of another game: the War library does not
  ///   take a folder of it in its search path
  /// </summary>
  TWarStackCapture = class
  strict private
    const
      MAX_ADDRESSES = 48;
    type
      TAddresses = array[0..MAX_ADDRESSES] of NativeUInt;
      PAddresses = ^TAddresses;
    class var
      FCodeStart: NativeUInt;
      FCodeEnd: NativeUInt;
    class function Capture(ARecord: System.PExceptionRecord): Pointer; static;
    class function Describe(AInfo: Pointer): string; static;
    class procedure Release(AInfo: Pointer); static;
    class function LooksLikeReturn(AAddress: NativeUInt): Boolean; static;
  public
    /// <summary>Hooks Exception.GetExceptionStackInfoProc and its two companions</summary>
    class procedure Install; static;
    /// <summary>Where the code of the executable starts in memory (the base of the section .text)</summary>
    class function CodeStart: NativeUInt; static;
    /// <summary>The addresses kept for the exception, the nearest first; empty without Install</summary>
    class function AddressesOf(const AException: Exception): TArray<NativeUInt>; static;
  end;

implementation

uses
  Winapi.Windows;

{ TWarStackCapture }

class procedure TWarStackCapture.Install;
var
  LDos: PImageDosHeader;
  LNt: PImageNtHeaders;
begin
  LDos := PImageDosHeader(HInstance);
  LNt := PImageNtHeaders(NativeUInt(HInstance) + NativeUInt(LDos^._lfanew));
  FCodeStart := NativeUInt(HInstance) + LNt^.OptionalHeader.BaseOfCode;
  FCodeEnd := FCodeStart + LNt^.OptionalHeader.SizeOfCode;
  Exception.GetExceptionStackInfoProc := Capture;
  Exception.GetStackInfoStringProc := Describe;
  Exception.CleanUpStackInfoProc := Release;
end;

class function TWarStackCapture.CodeStart: NativeUInt;
begin
  Result := FCodeStart;
end;

class function TWarStackCapture.LooksLikeReturn(AAddress: NativeUInt): Boolean;
begin
  Result := False;
  if (AAddress < FCodeStart + 7) or (AAddress >= FCodeEnd) then
    Exit;
  // CALL rel32 (E8), CALL through a register or memory (FF /2: two, three or six bytes; a REX prefix is before them)
  if PByte(AAddress - 5)^ = $E8 then
    Exit(True);
  if (PByte(AAddress - 2)^ = $FF) and ((PByte(AAddress - 1)^ and $38) = $10) then
    Exit(True);
  if (PByte(AAddress - 3)^ = $FF) and ((PByte(AAddress - 2)^ and $38) = $10) then
    Exit(True);
  if (PByte(AAddress - 6)^ = $FF) and ((PByte(AAddress - 5)^ and $38) = $10) then
    Exit(True);
end;

class function TWarStackCapture.Capture(ARecord: System.PExceptionRecord): Pointer;
var
  LAddresses: PAddresses;
  LInfo: TMemoryBasicInformation;
  LWord: PNativeUInt;
  LTop: NativeUInt;
  LCount: Integer;
  LMarker: NativeUInt;
begin
  New(LAddresses);
  FillChar(LAddresses^, SizeOf(TAddresses), 0);
  Result := LAddresses;
  LCount := 0;
  // the exception address first: with a raise it is the instruction after the call that raised
  if Assigned(ARecord) and LooksLikeReturn(NativeUInt(ARecord^.ExceptionAddress)) then
  begin
    LAddresses^[LCount] := NativeUInt(ARecord^.ExceptionAddress);
    Inc(LCount);
  end;
  // the stack goes from this local up to the end of its region of committed memory
  LMarker := 0;
  LWord := @LMarker;
  if VirtualQuery(LWord, LInfo, SizeOf(LInfo)) = 0 then
    Exit;
  LTop := NativeUInt(LInfo.BaseAddress) + LInfo.RegionSize;
  while (NativeUInt(LWord) + SizeOf(NativeUInt) <= LTop) and (LCount < MAX_ADDRESSES) do
  begin
    if LooksLikeReturn(LWord^) then
    begin
      LAddresses^[LCount] := LWord^;
      Inc(LCount);
    end;
    Inc(LWord);
  end;
end;

class function TWarStackCapture.Describe(AInfo: Pointer): string;
var
  LAddresses: PAddresses;
  LIndex: Integer;
begin
  Result := '';
  LAddresses := AInfo;
  if not Assigned(LAddresses) then
    Exit;
  LIndex := 0;
  while (LIndex < MAX_ADDRESSES) and (LAddresses^[LIndex] <> 0) do
  begin
    if Result <> '' then
      Result := Result + ' ';
    Result := Result + IntToHex(LAddresses^[LIndex], SizeOf(NativeUInt) * 2);
    Inc(LIndex);
  end;
end;

class procedure TWarStackCapture.Release(AInfo: Pointer);
begin
  if Assigned(AInfo) then
    Dispose(PAddresses(AInfo));
end;

class function TWarStackCapture.AddressesOf(const AException: Exception): TArray<NativeUInt>;
var
  LAddresses: PAddresses;
  LCount: Integer;
  LIndex: Integer;
begin
  Result := nil;
  LAddresses := AException.StackInfo;
  if not Assigned(LAddresses) then
    Exit;
  LCount := 0;
  while (LCount < MAX_ADDRESSES) and (LAddresses^[LCount] <> 0) do
    Inc(LCount);
  SetLength(Result, LCount);
  for LIndex := 0 to LCount - 1 do
    Result[LIndex] := LAddresses^[LIndex];
end;

end.
