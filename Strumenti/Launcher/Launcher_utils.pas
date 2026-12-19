{******************************************************************************}
{                                                                              }
{  DelphiDoom: Launcher_utils                                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit Launcher_utils;

interface

uses
  Windows,
  classes;

type
  PNetResourceArray = ^TNetResourceArray;
  TNetResourceArray = array[0..100] of TNetResource;

  /// <summary>
  ///   The routines of this unit as static methods with the text and the names of the old free routines (issue #266):
  ///   same unit, no virtual call and no interface
  /// </summary>
  TLauncherSystemRoutines = class sealed
  private
    // the handle of the mutex that keeps a second Launcher from starting; set by the initialization of the unit
    class var
      FMutexHandle: THandle;
  strict private
    class function CreateNetResourceList(AResourceType: DWord;
                                  ANetResource: PNetResource;
                                  out AEntries: DWord;
                                  out AList: PNetResourceArray): Boolean; static;
    class procedure ScanNetworkResources(AResourceType, ADisplayType: DWord; AList: TStrings); static;
  public
    /// <summary>The two numbers of a text like 640x480.</summary>
    class function Get2Ints(const AText: string; var AI1, AI2: integer): boolean; static;
    /// <summary>Opens an address with the program of the shell.</summary>
    class procedure I_GoToWebPage(const ACmd: string); static;
    /// <summary>Opens a mail to the author.</summary>
    class procedure I_SendMail; static;
    /// <summary>The nominal clock of the processor in MHz.</summary>
    class function GetCPUSpeed(const ADelayTime: integer = 500): Double; static;
    /// <summary>True when Winsock starts.</summary>
    class function I_WinsockEnabled: Boolean; static;
    /// <summary>The computers of the network.</summary>
    class procedure I_GetNetComputeList(AList: TStrings); static;
    /// <summary>The computers of the network without this one.</summary>
    class procedure I_GetNetComputeListWithOutLocal(AList: TStrings); static;
    /// <summary>The name of a computer without the leading backslashes.</summary>
    class function I_GetComputerName(const AName: string): string; static;
    /// <summary>True when the drive (the one of the program by default) is a CD-ROM.</summary>
    class function I_IsCDRomDrive(const ADrive: char = #0): boolean; static;
    /// <summary>Splits a text at the first splitter.</summary>
    class procedure splitstring(const AInp: string; var AOut1, AOut2: string; const ASplitter: string = ' '); static;
    /// <summary>The first word of a text.</summary>
    class function firstword(const AInp: string; const ASplitter: string = ' '): string; static;
    /// <summary>The number of processors.</summary>
    class function I_GetNumCPUs: integer; static;
    /// <summary>The width of the screen.</summary>
    class function I_ScreenWidth: integer; static;
    /// <summary>The height of the screen.</summary>
    class function I_ScreenHeight: integer; static;
    /// <summary>Makes the program DPI aware.</summary>
    class function I_SetDPIAwareness: boolean; static;
    /// <summary>The DPI of a window.</summary>
    class function I_GetWindowDPI(const AH: THandle): integer; static;
  end;

implementation

uses
  WinSock,
  sysutils,
  dialogs;

type
  shellexecute_t = function (hWnd: HWND; Operation, FileName, Parameters,
    Directory: PChar; ShowCmd: Integer): HINST; stdcall;

type
  dpiproc_t = function: BOOL; stdcall;
  dpiproc2_t = function(value: integer): HRESULT; stdcall;

class function TLauncherSystemRoutines.Get2Ints(const AText: string; var AI1, AI2: integer): boolean;
var
  LP: integer;
  LS1, LS2: string;
begin
  LP := Pos('x', AText);
  if LP <= 0 then
  begin
    result := false;
    exit;
  end;

  LS1 := Copy(AText, 1, LP - 1);
  LS2 := Copy(AText, LP + 1, length(AText) - LP);

  AI1 := StrToIntDef(LS1, -1);
  AI2 := StrToIntDef(LS2, -1);

  result := (AI1 > 0) and (AI2 > 0);

end;

//
// JVAL
// Dynamically get ShellExecute function to avoid malicius detection of
// some antivirus programs
//
class procedure TLauncherSystemRoutines.I_GoToWebPage(const ACmd: string);
var
  LShellexecutefunc: shellexecute_t;
  LInst: THandle;
begin
  LInst := LoadLibrary('shell32');
  LShellexecutefunc := GetProcAddress(LInst, 'ShellExecuteW');
  LShellexecutefunc(0, 'open', PChar(ACmd), nil, nil, SW_SHOWNORMAL);
  FreeLibrary(LInst);
end;

resourceString
  rsMailTo = 'mailto';
  rsJimmyValavanis = 'jimmyvalavanis';
  rsProvider = 'yahoo.gr';
  rsSubject = 'subject';
  rsFmtMail = '%s:%s@%s?%s=%s';

class procedure TLauncherSystemRoutines.I_SendMail;
var
  LShellexecutefunc: shellexecute_t;
  LInst: THandle;
begin
  LInst := LoadLibrary('shell32');
  LShellexecutefunc := GetProcAddress(LInst, 'ShellExecuteW');
  LShellexecutefunc(0, 'open',
        PChar(Format(rsFmtMail, [rsMailTo, rsJimmyValavanis, rsProvider, rsSubject, 'DelphiDoom Launcher'])),
          nil, nil, SW_SHOWNORMAL);
  FreeLibrary(LInst);
end;

// No inline asm (issue #41): the nominal clock (MHz) comes from the registry, at 32 and at
// 64 bit alike. The old 32 bit code measured it with RDTSC around a Sleep(DelayTime).
class function TLauncherSystemRoutines.GetCPUSpeed(const ADelayTime: integer = 500): Double;
var
  LKey: HKEY;
  LValue: DWORD;
  LValueSize: DWORD;
begin
  Result := 0.0;
  if RegOpenKeyEx(HKEY_LOCAL_MACHINE, 'HARDWARE\DESCRIPTION\System\CentralProcessor\0',
    0, KEY_READ, LKey) = ERROR_SUCCESS then
  begin
    LValueSize := SizeOf(LValue);
    if RegQueryValueEx(LKey, '~MHz', nil, nil, @LValue, @LValueSize) = ERROR_SUCCESS then
      Result := LValue;
    RegCloseKey(LKey);
  end;
end;

class function TLauncherSystemRoutines.I_WinsockEnabled: Boolean;
var
  LWsaData: TWSAData;
begin
  Result := True;
  case WSAStartup($0101, LWsaData) of
    WSAEINVAL,
    WSASYSNOTREADY,
    WSAVERNOTSUPPORTED:
      Result := False;
  else
    WSACleanup;
  end;
end;

class function TLauncherSystemRoutines.CreateNetResourceList(AResourceType: DWord;
                              ANetResource: PNetResource;
                              out AEntries: DWord;
                              out AList: PNetResourceArray): Boolean;
var
  LEnumHandle: THandle;
  LBufSize: DWord;
  LRes: DWord;
begin
  Result := False;
  AList := Nil;
  AEntries := 0;
  if WNetOpenEnum(RESOURCE_GLOBALNET,
                  AResourceType,
                  0,
                  ANetResource,
                  LEnumHandle) = NO_ERROR then
  begin
    try
      LBufSize := $4000;  // 16 kByte
      GetMem(AList, LBufSize);
      try
        repeat
          AEntries := DWord(-1);
          FillChar(AList^, LBufSize, 0);
          LRes := WNetEnumResource(LEnumHandle, AEntries, AList, LBufSize);
          if LRes = ERROR_MORE_DATA then
          begin
            ReAllocMem(AList, LBufSize);
          end;
        until LRes <> ERROR_MORE_DATA;
        Result := LRes = NO_ERROR;
        if not Result then
        begin
          FreeMem(AList);
          AList := Nil;
          AEntries := 0;
        end;
      except
        FreeMem(AList);
        raise;
      end;
    finally
      WNetCloseEnum(LEnumHandle);
    end;
  end;
end;

class procedure TLauncherSystemRoutines.ScanNetworkResources(AResourceType, ADisplayType: DWord; AList: TStrings);
  procedure ScanLevel(ANetResource: PNetResource);
  var
    LEntries: DWord;
    LNetResourceList: PNetResourceArray;
    LI: Integer;
  begin
    if CreateNetResourceList(AResourceType, ANetResource, LEntries, LNetResourceList) then
    try
      for LI := 0 to Integer(LEntries) - 1 do
      begin
        if (ADisplayType = RESOURCEDISPLAYTYPE_GENERIC) or
          (LNetResourceList[LI].dwDisplayType = ADisplayType) then
        begin
          AList.AddObject(LNetResourceList[LI].lpRemoteName,
                        Pointer(LNetResourceList[LI].dwDisplayType));
        end;
        if (LNetResourceList[LI].dwUsage and RESOURCEUSAGE_CONTAINER) <> 0 then
          ScanLevel(@LNetResourceList[LI]);
      end;
    finally
      FreeMem(LNetResourceList);
    end;
  end;
begin
  if TLauncherSystemRoutines.I_WinsockEnabled then
    ScanLevel(nil);
end;

class procedure TLauncherSystemRoutines.I_GetNetComputeList(AList: TStrings);
begin
  AList.Clear;
  TLauncherSystemRoutines.ScanNetworkResources(RESOURCETYPE_DISK, RESOURCEDISPLAYTYPE_SERVER, AList);
end;

class function TLauncherSystemRoutines.I_GetComputerName(const AName: string): string;
begin
  if Pos('\\', AName) = 1 then
    result := Copy(AName, 3, Length(AName) - 2)
  else
    result := AName;
end;

class procedure TLauncherSystemRoutines.I_GetNetComputeListWithOutLocal(AList: TStrings);
var
  LBuff: array[0..1023] of AnsiChar;
  LWsaData: TWSAData;
  LLocal: string;
  LI: integer;
  LStmp: string;
begin
  I_GetNetComputeList(AList);
  case WSAStartup($0101, LWsaData) of
    WSAEINVAL,
    WSASYSNOTREADY,
    WSAVERNOTSUPPORTED: exit;

  else
    begin
      GetHostName(LBuff, 1024);
      LLocal := string(PAnsiChar(@LBuff[0]));
      WSACleanup;
    end;
  end;

  LLocal := UpperCase(LLocal);
  LLocal := I_GetComputerName(LLocal);
  for LI := AList.Count - 1 downto 0 do
  begin
    LStmp := UpperCase(AList.Strings[LI]);
    LStmp := I_GetComputerName(LStmp);
    if LStmp = LLocal then
      AList.Delete(LI);
  end;

end;

class function TLauncherSystemRoutines.I_IsCDRomDrive(const ADrive: char = #0): boolean;
var
  LDrv: array[0..3] of char;
  LPrm: string;
  LI: integer;
begin
  if ADrive = #0 then
  begin
    LPrm := ParamStr(0);
    if length(LPrm) > 4 then
    begin
      for LI := 0 to 2 do
        LDrv[LI] := LPrm[LI + 1];
      LDrv[3] := #0;
      result := GetDriveType(LDrv) = DRIVE_CDROM;
    end
    else
      result := GetDriveType(nil) = DRIVE_CDROM
  end
  else
  begin
    LDrv[0] := ADrive;
    LDrv[1] := ':';
    LDrv[2] := '\';
    LDrv[3] := #0;
    result := GetDriveType(LDrv) = DRIVE_CDROM;
  end;
end;

class procedure TLauncherSystemRoutines.splitstring(const AInp: string; var AOut1, AOut2: string; const ASplitter: string = ' ');
var
  LP: integer;
begin
  LP := Pos(ASplitter, AInp);
  if LP = 0 then
  begin
    AOut1 := AInp;
    AOut2 := '';
  end
  else
  begin
    AOut1 := Trim(Copy(AInp, 1, LP - 1));
    AOut2 := Trim(Copy(AInp, LP + 1, Length(AInp) - LP));
  end;
end;

class function TLauncherSystemRoutines.firstword(const AInp: string; const ASplitter: string = ' '): string;
var
  LTmp: string;
begin
  splitstring(AInp, result, LTmp, ASplitter);
end;

class function TLauncherSystemRoutines.I_GetNumCPUs: integer;
var
  LInfo: TSystemInfo;
begin
  GetSystemInfo(LInfo);
  result := LInfo.dwNumberOfProcessors;
end;

class function TLauncherSystemRoutines.I_ScreenWidth: integer;
begin
  result := GetSystemMetrics(SM_CXSCREEN);
end;

class function TLauncherSystemRoutines.I_ScreenHeight: integer;
begin
  result := GetSystemMetrics(SM_CYSCREEN);
end;

class function TLauncherSystemRoutines.I_SetDPIAwareness: boolean;
var
  LDpifunc: dpiproc_t;
  LDpifunc2: dpiproc2_t;
  LDllinst: THandle;
begin
  result := false;

  LDllinst := LoadLibrary('Shcore.dll');
  if LDllinst <> 0 then
  begin
    LDpifunc2 := GetProcAddress(LDllinst, 'SetProcessDpiAwareness');
    if assigned(LDpifunc2) then
    begin
      result := LDpifunc2(2) = S_OK;
      if not result then
        result := LDpifunc2(1) = S_OK;
    end;
    FreeLibrary(LDllinst);
    exit;
  end;

  LDllinst := LoadLibrary('user32');
  LDpifunc := GetProcAddress(LDllinst, 'SetProcessDPIAware');
  if assigned(LDpifunc) then
    result := LDpifunc;
  FreeLibrary(LDllinst);
end;

class function TLauncherSystemRoutines.I_GetWindowDPI(const AH: THandle): integer;
var
  LDpifunc2: dpiproc2_t;
  LDllinst: THandle;
begin
  LDllinst := LoadLibrary(user32);
  LDpifunc2 := GetProcAddress(LDllinst, 'GetDpiForWindow');
  if assigned(LDpifunc2) then
    result := LDpifunc2(AH)
  else
    result := 96;

  FreeLibrary(LDllinst);
end;

initialization
  TLauncherSystemRoutines.FMutexHandle := CreateMutex(nil, True, 'DelphiDoom Launcher');
  if GetLastError = ERROR_ALREADY_EXISTS then
  begin
    ShowMessage('Program is already running!');
    halt;
  end;

finalization
  if TLauncherSystemRoutines.FMutexHandle <> 0 then
    CloseHandle(TLauncherSystemRoutines.FMutexHandle);

end.

