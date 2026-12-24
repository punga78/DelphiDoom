{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the engine system library - the old crash filter       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.EngineSystem.LegacyCrash;

// CrashFilter of i_crashlog.pas as it was at cb5a45e3 (git show cb5a45e3:IdTech1\Base\i_crashlog.pas). The body is
// the old one; what changed is the file name (a parameter instead of crash.txt next to the executable)
// and the types of the exception, which are the ones of Winapi.Windows. A 32 bit unit: on Win64 it is empty.

{$Q-}
{$R-}

interface

{$IFDEF CPUX86}
uses
  Winapi.Windows;

type
  PLegacyExceptionInfo = ^TExceptionPointers;

procedure LegacyCrashFilter(AEp: PLegacyExceptionInfo; const AFilename: AnsiString);
{$ENDIF}

implementation

{$IFDEF CPUX86}
const
  CL_EXCEPTION_ACCESS_VIOLATION = $C0000005;

var
  crashfile: THandle = INVALID_HANDLE_VALUE;

procedure CL_Write(const AText: PAnsiChar);
var
  LWritten: DWORD;
begin
  WriteFile(crashfile, AText^, lstrlenA(AText), LWritten, nil);
end;

procedure CL_Hex(const AV: Cardinal);
const
  digits: array[0..15] of AnsiChar = '0123456789ABCDEF';
var
  LBuf: array[0..9] of AnsiChar;
  LI: integer;
begin
  for LI := 0 to 7 do
    LBuf[LI] := digits[(AV shr ((7 - LI) * 4)) and $F];
  LBuf[8] := ' ';
  LBuf[9] := #0;
  CL_Write(LBuf);
end;

procedure CL_Line(const AName: PAnsiChar; const AV: Cardinal);
begin
  CL_Write(AName);
  CL_Hex(AV);
  CL_Write(#13#10);
end;

procedure LegacyCrashFilter(AEp: PLegacyExceptionInfo; const AFilename: AnsiString);
var
  LI: integer;
  LImgbase, LImgsize: Cardinal;
  LCtx: PContext;
  LSp: PCardinal;
  LFp: PCardinal;
  LV: Cardinal;
  LNt: PImageNtHeaders;
begin
  crashfile := CreateFileA(PAnsiChar(AFilename), GENERIC_WRITE, 0, nil, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if crashfile = INVALID_HANDLE_VALUE then
    Exit;

  LImgbase := Cardinal(GetModuleHandle(nil));
  LNt := PImageNtHeaders(LImgbase + Cardinal(PImageDosHeader(LImgbase)._lfanew));
  LImgsize := LNt.OptionalHeader.SizeOfImage;
  LCtx := AEp.ContextRecord;

  CL_Write('DelphiDoom crash report'#13#10);
  CL_Line('ExceptionCode   ', AEp.ExceptionRecord.ExceptionCode);
  CL_Line('ExceptionAddr   ', Cardinal(AEp.ExceptionRecord.ExceptionAddress));
  CL_Line('ImageBase       ', LImgbase);
  CL_Line('ImageSize       ', LImgsize);
  CL_Line('ThreadId        ', GetCurrentThreadId);
  LV := Cardinal(AEp.ExceptionRecord.ExceptionAddress);
  if (LV >= LImgbase) and (LV < LImgbase + LImgsize) then
    CL_Line('Addr-ImageBase  ', LV - LImgbase)
  else
    CL_Write('Addr is outside the executable image'#13#10);
  if (AEp.ExceptionRecord.ExceptionCode = CL_EXCEPTION_ACCESS_VIOLATION) and
     (AEp.ExceptionRecord.NumberParameters >= 2) then
  begin
    CL_Line('AV operation    ', AEp.ExceptionRecord.ExceptionInformation[0]);
    CL_Line('AV address      ', AEp.ExceptionRecord.ExceptionInformation[1]);
  end;

  CL_Line('EIP ', LCtx.Eip);
  CL_Line('ESP ', LCtx.Esp);
  CL_Line('EBP ', LCtx.Ebp);
  CL_Line('EAX ', LCtx.Eax);
  CL_Line('EBX ', LCtx.Ebx);
  CL_Line('ECX ', LCtx.Ecx);
  CL_Line('EDX ', LCtx.Edx);
  CL_Line('ESI ', LCtx.Esi);
  CL_Line('EDI ', LCtx.Edi);

  // Walk the EBP chain: return addresses as offsets from the image base
  CL_Write(#13#10'EBP chain (return address - ImageBase):'#13#10);
  LFp := PCardinal(LCtx.Ebp);
  for LI := 0 to 31 do
  begin
    if (not Assigned(LFp)) or IsBadReadPtr(LFp, 8) then
      Break;
    LV := PCardinal(Cardinal(LFp) + 4)^;
    if (LV >= LImgbase) and (LV < LImgbase + LImgsize) then
      CL_Line('  ', LV - LImgbase)
    else
      CL_Line('  (outside) ', LV);
    if PCardinal(LFp)^ <= Cardinal(LFp) then
      Break;
    LFp := PCardinal(LFp^);
  end;

  // Stack scan: any dword that looks like a code address inside the image
  CL_Write(#13#10'Stack scan (code addresses - ImageBase):'#13#10);
  LSp := PCardinal(LCtx.Esp);
  for LI := 0 to 511 do
  begin
    if IsBadReadPtr(LSp, 4) then
      Break;
    LV := LSp^;
    if (LV >= LImgbase + $1000) and (LV < LImgbase + LImgsize) then
      CL_Line('  ', LV - LImgbase);
    Inc(LSp);
  end;

  CloseHandle(crashfile);
end;
{$ENDIF}

end.
