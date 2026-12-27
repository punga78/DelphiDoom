{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - check of the paths given by the client             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Workspace;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.IOUtils,
  System.StrUtils,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Workspace.Intf;

type
  /// <summary>
  ///   The workspace folder (read and write) and the read-only folders. A path is taken apart
  ///   before Windows can read it differently: no UNC or \\?\ paths, no drive-relative paths
  ///   (C:file), no alternate data streams, no device names (CON, NUL.wad), no names ending with
  ///   a dot or a space, no reparse point (link, junction) on the way; then the full path must
  ///   start with one of the folders followed by a separator (C:\work2 is not inside C:\work)
  /// </summary>
  TMcpWorkspace = class(TInterfacedObject, IMcpWorkspace)
  strict private
    FRoot: string;
    FReadOnlyRoots: TArray<string>;
    class function NormalizeRoot(const AFolder: string): string; static;
    class procedure CheckSyntax(const APath: string); static;
    class procedure CheckNames(const APath: string); static;
    class function IsDeviceName(const AName: string): Boolean; static;
    class function IsInside(const AFullPath, ARoot: string): Boolean; static;
    class procedure CheckNoReparsePoint(const AFullPath, ARoot: string); static;
    function FullPath(const APath: string): string;
  public
    /// <summary>
    ///   ARoot must be an existing folder; so must every one of AReadOnlyRoots. Raises
    ///   EMcpPathException otherwise
    /// </summary>
    constructor Create(const ARoot: string; const AReadOnlyRoots: TArray<string>);
    /// <summary>Getter of Root</summary>
    function GetRoot: string;
    /// <summary>Full path of a file or folder to read, in the workspace or in a read-only folder</summary>
    function ResolveForRead(const APath: string): string;
    /// <summary>Full path of a file to write, strictly inside the workspace</summary>
    function ResolveForWrite(const APath: string): string;
    /// <summary>The path relative to the workspace when it is inside, else the path itself</summary>
    function DisplayPath(const AFullPath: string): string;
  end;

implementation

uses
  Winapi.Windows;

const
  // FILE_ATTRIBUTE_REPARSE_POINT of Windows: symbolic links, junctions, mount points
  REPARSE_POINT_ATTRIBUTE = FILE_ATTRIBUTE_REPARSE_POINT;
  FORBIDDEN_CHARACTERS = '<>"|?*';
  DEVICE_NAMES: array[0..23] of string = ('CON', 'PRN', 'AUX', 'NUL', 'CONIN$', 'CONOUT$',
    'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9',
    'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9');

resourcestring
  SNoFolder = 'The folder "%s" does not exist';
  SEmptyPath = 'The path is empty';
  SBadCharacter = 'The path "%s" contains a character not allowed in a file name';
  SNetworkPath = 'UNC and device paths are not allowed: "%s"';
  SDriveRelative = 'Drive-relative paths and alternate data streams are not allowed: "%s"';
  SRootRelative = 'A path starting with a separator has no drive: "%s"';
  SDeviceName = 'The path "%s" names a device';
  STrailingDot = 'A name ending with a dot or a space is not allowed: "%s"';
  SOutsideRead = 'The path "%s" is outside the workspace and the read-only folders';
  SOutsideWrite = 'The path "%s" is outside the workspace: the server writes only there';
  SReparsePoint = 'The path "%s" goes through a link or a junction';
  SReadOnlyFolder = 'The path "%s" is in a read-only folder';

{ TMcpWorkspace }

constructor TMcpWorkspace.Create(const ARoot: string; const AReadOnlyRoots: TArray<string>);
var
  LIndex: Integer;
begin
  inherited Create;
  FRoot := NormalizeRoot(ARoot);
  SetLength(FReadOnlyRoots, Length(AReadOnlyRoots));
  for LIndex := 0 to High(AReadOnlyRoots) do
    FReadOnlyRoots[LIndex] := NormalizeRoot(AReadOnlyRoots[LIndex]);
end;

class function TMcpWorkspace.NormalizeRoot(const AFolder: string): string;
begin
  if (Trim(AFolder) = '') or not TDirectory.Exists(AFolder) then
    raise EMcpPathException.CreateFmt(SNoFolder, [AFolder]);
  Result := IncludeTrailingPathDelimiter(TPath.GetFullPath(AFolder));
end;

class procedure TMcpWorkspace.CheckSyntax(const APath: string);
var
  LCharacter: Char;
  LColon: Integer;
begin
  if APath = '' then
    raise EMcpPathException.Create(SEmptyPath);
  for LCharacter in APath do
    if (LCharacter < ' ') or (Pos(LCharacter, FORBIDDEN_CHARACTERS) > 0) then
      raise EMcpPathException.CreateFmt(SBadCharacter, [APath]);
  if (Length(APath) >= 2) and CharInSet(APath[1], ['\', '/']) and CharInSet(APath[2], ['\', '/']) then
    raise EMcpPathException.CreateFmt(SNetworkPath, [APath]);
  if CharInSet(APath[1], ['\', '/']) then
    raise EMcpPathException.CreateFmt(SRootRelative, [APath]);
  LColon := Pos(':', APath);
  if LColon > 0 then
  begin
    // only "X:\..." is accepted: "X:name" depends on the current folder of the drive, and any
    // other colon names an alternate data stream
    if (LColon <> 2) or not CharInSet(APath[1], ['A'..'Z', 'a'..'z']) or (Length(APath) < 3) or
       not CharInSet(APath[3], ['\', '/']) or (Pos(':', APath, LColon + 1) > 0) then
      raise EMcpPathException.CreateFmt(SDriveRelative, [APath]);
  end;
end;

class function TMcpWorkspace.IsDeviceName(const AName: string): Boolean;
var
  LBase: string;
  LDot: Integer;
  LDevice: string;
begin
  LBase := AName;
  LDot := Pos('.', LBase);
  if LDot > 0 then
    LBase := Copy(LBase, 1, LDot - 1);
  LBase := UpperCase(TrimRight(LBase));
  for LDevice in DEVICE_NAMES do
    if LBase = LDevice then
      Exit(True);
  Result := False;
end;

class procedure TMcpWorkspace.CheckNames(const APath: string);
var
  LName: string;
  LLast: Char;
begin
  for LName in APath.Split(['\', '/']) do
  begin
    if (LName = '') or (LName = '.') or (LName = '..') then
      Continue;
    if (Length(LName) = 2) and (LName[2] = ':') then
      Continue;
    LLast := LName[Length(LName)];
    if (LLast = '.') or (LLast = ' ') then
      raise EMcpPathException.CreateFmt(STrailingDot, [APath]);
    if IsDeviceName(LName) then
      raise EMcpPathException.CreateFmt(SDeviceName, [APath]);
  end;
end;

class function TMcpWorkspace.IsInside(const AFullPath, ARoot: string): Boolean;
begin
  Result := (Length(AFullPath) > Length(ARoot)) and StartsText(ARoot, AFullPath);
end;

class procedure TMcpWorkspace.CheckNoReparsePoint(const AFullPath, ARoot: string);
var
  LCurrent: string;
  LName: string;
  LAttributes: Cardinal;
begin
  LCurrent := ExcludeTrailingPathDelimiter(ARoot);
  for LName in Copy(AFullPath, Length(ARoot) + 1, MaxInt).Split([PathDelim]) do
  begin
    if LName = '' then
      Continue;
    LCurrent := LCurrent + PathDelim + LName;
    LAttributes := GetFileAttributes(PChar(LCurrent));
    if LAttributes = INVALID_FILE_ATTRIBUTES then
      // the rest does not exist yet: nothing on the way can be a link
      Exit;
    if (LAttributes and REPARSE_POINT_ATTRIBUTE) <> 0 then
      raise EMcpPathException.CreateFmt(SReparsePoint, [AFullPath]);
  end;
end;

function TMcpWorkspace.FullPath(const APath: string): string;
begin
  CheckSyntax(APath);
  CheckNames(APath);
  if Pos(':', APath) = 2 then
    Result := TPath.GetFullPath(APath)
  else
    Result := TPath.GetFullPath(FRoot + APath);
end;

function TMcpWorkspace.GetRoot: string;
begin
  Result := FRoot;
end;

function TMcpWorkspace.ResolveForRead(const APath: string): string;
var
  LRoot: string;
begin
  Result := FullPath(APath);
  if IsInside(Result, FRoot) or SameText(IncludeTrailingPathDelimiter(Result), FRoot) then
  begin
    CheckNoReparsePoint(Result, FRoot);
    Exit;
  end;
  for LRoot in FReadOnlyRoots do
    if IsInside(Result, LRoot) or SameText(IncludeTrailingPathDelimiter(Result), LRoot) then
    begin
      CheckNoReparsePoint(Result, LRoot);
      Exit;
    end;
  raise EMcpPathException.CreateFmt(SOutsideRead, [APath]);
end;

function TMcpWorkspace.ResolveForWrite(const APath: string): string;
var
  LRoot: string;
begin
  Result := FullPath(APath);
  if not IsInside(Result, FRoot) then
    raise EMcpPathException.CreateFmt(SOutsideWrite, [APath]);
  // a read-only folder inside the workspace stays read-only
  for LRoot in FReadOnlyRoots do
    if IsInside(Result, LRoot) or SameText(IncludeTrailingPathDelimiter(Result), LRoot) then
      raise EMcpPathException.CreateFmt(SReadOnlyFolder, [APath]);
  CheckNoReparsePoint(Result, FRoot);
end;

function TMcpWorkspace.DisplayPath(const AFullPath: string): string;
begin
  if IsInside(AFullPath, FRoot) then
    Result := Copy(AFullPath, Length(FRoot) + 1, MaxInt)
  else
    Result := AFullPath;
end;

end.
