{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - starts a program with CreateProcess                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.WindowsProcessRunner;

{$I DelphiDoom.Mcp.inc}

interface

uses
  Winapi.Windows,
  System.SysUtils,
  DelphiDoom.Mcp.GameRun.Types,
  DelphiDoom.Mcp.ProcessRunner.Intf;

type
  /// <summary>
  ///   IMcpProcessRunner with CreateProcess: no console window (CREATE_NO_WINDOW), standard input
  ///   from NUL, standard output and error to the files of the request (never the handles of the
  ///   server, which carry the protocol), the process in a job object that ends it when the job is
  ///   closed (so that it does not outlive the server), and TerminateProcess at the timeout
  /// </summary>
  TMcpWindowsProcessRunner = class(TInterfacedObject, IMcpProcessRunner)
  strict private
    const
      // milliseconds to wait for a process that has been told to end
      TERMINATE_WAIT_MILLISECONDS = 5000;
    class function OpenInheritable(const AFileName: string; AAccess, ADisposition: Cardinal): THandle; static;
    class function CreateKillJob: THandle; static;
    class function CurrentEnvironment: TArray<string>; static;
  public
    /// <summary>Runs the program of ARequest to its end or to the timeout</summary>
    function Run(const ARequest: TMcpProcessRequest): TMcpProcessResult;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.ProcessLaunch;

const
  NULL_DEVICE = 'NUL';
  JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE = $00002000;
  JOB_OBJECT_EXTENDED_LIMIT_INFORMATION_CLASS = 9;

type
  // JOBOBJECT_EXTENDED_LIMIT_INFORMATION of the SDK (not declared by Winapi.Windows of Delphi 11)
  TIoCounters = record
    ReadOperationCount: UInt64;
    WriteOperationCount: UInt64;
    OtherOperationCount: UInt64;
    ReadTransferCount: UInt64;
    WriteTransferCount: UInt64;
    OtherTransferCount: UInt64;
  end;

  TJobBasicLimitInformation = record
    PerProcessUserTimeLimit: Int64;
    PerJobUserTimeLimit: Int64;
    LimitFlags: DWORD;
    MinimumWorkingSetSize: NativeUInt;
    MaximumWorkingSetSize: NativeUInt;
    ActiveProcessLimit: DWORD;
    Affinity: NativeUInt;
    PriorityClass: DWORD;
    SchedulingClass: DWORD;
  end;

  TJobExtendedLimitInformation = record
    BasicLimitInformation: TJobBasicLimitInformation;
    IoInfo: TIoCounters;
    ProcessMemoryLimit: NativeUInt;
    JobMemoryLimit: NativeUInt;
    PeakProcessMemoryUsed: NativeUInt;
    PeakJobMemoryUsed: NativeUInt;
  end;

function CreateJobObjectW(AJobAttributes: PSecurityAttributes; AName: PWideChar): THandle; stdcall;
  external kernel32 name 'CreateJobObjectW';
function SetInformationJobObject(AJob: THandle; AInfoClass: Integer; AInfo: Pointer;
  AInfoLength: DWORD): BOOL; stdcall; external kernel32 name 'SetInformationJobObject';
function AssignProcessToJobObject(AJob, AProcess: THandle): BOOL; stdcall;
  external kernel32 name 'AssignProcessToJobObject';

resourcestring
  SNoFile = 'Can not open %s for the program: %s';
  SNoStart = 'Can not start %s: %s';

{ TMcpWindowsProcessRunner }

class function TMcpWindowsProcessRunner.OpenInheritable(const AFileName: string;
  AAccess, ADisposition: Cardinal): THandle;
var
  LSecurity: TSecurityAttributes;
begin
  LSecurity := Default(TSecurityAttributes);
  LSecurity.nLength := SizeOf(LSecurity);
  LSecurity.bInheritHandle := True;
  Result := CreateFile(PChar(AFileName), AAccess, FILE_SHARE_READ or FILE_SHARE_WRITE, @LSecurity,
    ADisposition, FILE_ATTRIBUTE_NORMAL, 0);
  if Result = INVALID_HANDLE_VALUE then
    raise EMcpToolException.CreateFmt(SNoFile, [AFileName, SysErrorMessage(GetLastError)]);
end;

class function TMcpWindowsProcessRunner.CreateKillJob: THandle;
var
  LLimits: TJobExtendedLimitInformation;
begin
  // without a job the game would go on after the server; a failure here is not fatal
  Result := CreateJobObjectW(nil, nil);
  if Result = 0 then
    Exit;
  LLimits := Default(TJobExtendedLimitInformation);
  LLimits.BasicLimitInformation.LimitFlags := JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
  if not SetInformationJobObject(Result, JOB_OBJECT_EXTENDED_LIMIT_INFORMATION_CLASS, @LLimits,
    SizeOf(LLimits)) then
  begin
    CloseHandle(Result);
    Result := 0;
  end;
end;

class function TMcpWindowsProcessRunner.CurrentEnvironment: TArray<string>;
var
  LBlock: PChar;
  LCursor: PChar;
  LVariable: string;
begin
  Result := nil;
  LBlock := GetEnvironmentStrings;
  if not Assigned(LBlock) then
    Exit;
  try
    LCursor := LBlock;
    while LCursor^ <> #0 do
    begin
      LVariable := LCursor;
      Result := Result + [LVariable];
      Inc(LCursor, Length(LVariable) + 1);
    end;
  finally
    FreeEnvironmentStrings(LBlock);
  end;
end;

function TMcpWindowsProcessRunner.Run(const ARequest: TMcpProcessRequest): TMcpProcessResult;
var
  LInput: THandle;
  LOutput: THandle;
  LError: THandle;
  LJob: THandle;
  LStartup: TStartupInfo;
  LProcess: TProcessInformation;
  LCommandLine: string;
  LEnvironment: string;
  LStart: UInt64;
  LExitCode: DWORD;
begin
  Result := Default(TMcpProcessResult);
  LCommandLine := TMcpProcessLaunch.CommandLine(ARequest.Executable, ARequest.Arguments);
  LEnvironment := TMcpProcessLaunch.EnvironmentBlock(
    TMcpProcessLaunch.MergeEnvironment(CurrentEnvironment, ARequest.Environment));
  // CreateProcess may write into the command line: it gets a copy of its own
  UniqueString(LCommandLine);
  // the handles of the protocol (the pipes of the client) must not reach the program: a copy
  // held by it would keep the pipe open
  SetHandleInformation(GetStdHandle(STD_INPUT_HANDLE), HANDLE_FLAG_INHERIT, 0);
  SetHandleInformation(GetStdHandle(STD_OUTPUT_HANDLE), HANDLE_FLAG_INHERIT, 0);
  SetHandleInformation(GetStdHandle(STD_ERROR_HANDLE), HANDLE_FLAG_INHERIT, 0);

  LInput := OpenInheritable(NULL_DEVICE, GENERIC_READ, OPEN_EXISTING);
  LOutput := INVALID_HANDLE_VALUE;
  LError := INVALID_HANDLE_VALUE;
  LJob := 0;
  try
    LOutput := OpenInheritable(ARequest.StandardOutputFile, GENERIC_WRITE, CREATE_ALWAYS);
    LError := OpenInheritable(ARequest.StandardErrorFile, GENERIC_WRITE, CREATE_ALWAYS);
    LStartup := Default(TStartupInfo);
    LStartup.cb := SizeOf(LStartup);
    LStartup.dwFlags := STARTF_USESTDHANDLES;
    LStartup.hStdInput := LInput;
    LStartup.hStdOutput := LOutput;
    LStartup.hStdError := LError;
    LProcess := Default(TProcessInformation);
    LJob := CreateKillJob;
    LStart := GetTickCount64;
    if not CreateProcess(PChar(ARequest.Executable), PChar(LCommandLine), nil, nil, True,
      CREATE_NO_WINDOW or CREATE_UNICODE_ENVIRONMENT or CREATE_SUSPENDED, PChar(LEnvironment),
      PChar(ARequest.WorkingFolder), LStartup, LProcess) then
      raise EMcpToolException.CreateFmt(SNoStart, [ARequest.Executable, SysErrorMessage(GetLastError)]);
    try
      if LJob <> 0 then
        AssignProcessToJobObject(LJob, LProcess.hProcess);
      ResumeThread(LProcess.hThread);
      if WaitForSingleObject(LProcess.hProcess, ARequest.TimeoutMilliseconds) = WAIT_TIMEOUT then
      begin
        Result.TimedOut := True;
        TerminateProcess(LProcess.hProcess, 1);
        WaitForSingleObject(LProcess.hProcess, TERMINATE_WAIT_MILLISECONDS);
      end;
      LExitCode := 0;
      GetExitCodeProcess(LProcess.hProcess, LExitCode);
      Result.ExitCode := LExitCode;
      Result.ElapsedMilliseconds := Cardinal(GetTickCount64 - LStart);
    finally
      CloseHandle(LProcess.hThread);
      CloseHandle(LProcess.hProcess);
    end;
  finally
    // closing the job ends what the program may have left running
    if LJob <> 0 then
      CloseHandle(LJob);
    if LError <> INVALID_HANDLE_VALUE then
      CloseHandle(LError);
    if LOutput <> INVALID_HANDLE_VALUE then
      CloseHandle(LOutput);
    CloseHandle(LInput);
  end;
end;

end.
