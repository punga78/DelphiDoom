{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - file system of id Tech 4: the real disk           }
{                                                                              }
{  Port of the file system of Doom 3 (id Software, GPL v3): Sys_ListFiles,     }
{  OpenOSFile and Sys_FileTimeStamp seen through one interface. Copyright (C)  }
{  1999-2011 id Software LLC, a ZeniMax Media company.                         }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software). This unit is derived     }
{  from it and is therefore available under the GNU General Public License,    }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Fs.Disk;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Wad.Fs.Intf;

type
  /// <summary>
  ///   IGameDisk on the disk of the machine (System.IOUtils). Case counts as much as the file system of
  ///   the OS makes it count; fs_caseSensitiveOS of the original (the cache of folder listings and the
  ///   search of a file by name when the OS is case sensitive) is not ported
  /// </summary>
  TGameDisk = class(TInterfacedObject, IGameDisk)
  public
    /// <summary>
    /// Lists the direct children of a folder: sub-folder names when AExtension is a slash,
    /// otherwise the names of the files that end with the extension, ignoring case.
    /// </summary>
    /// <param name="ADirectory">Folder to read.</param>
    /// <param name="AExtension">File name suffix such as .pk4, or a slash to list folders.</param>
    /// <returns>Bare names without the path; an empty array if the folder does not exist.</returns>
    function ListFiles(const ADirectory, AExtension: string): TArray<string>;
    /// <summary>
    /// Opens a file for reading with shared access.
    /// </summary>
    /// <returns>A stream owned by the caller, or nil if the file does not exist or cannot be opened.</returns>
    function OpenRead(const AFileName: string): TStream;
    /// <summary>
    /// Last write time of the file in UTC.
    /// </summary>
    /// <returns>Seconds since 1970-01-01 UTC (a time_t), or 0 if the file does not exist. Who shows it converts
    /// it to the local time.</returns>
    function FileTimestamp(const AFileName: string): Int64;
  end;

implementation

uses
  Winapi.Windows, System.IOUtils;

{ TGameDisk }

function TGameDisk.ListFiles(const ADirectory, AExtension: string): TArray<string>;
var
  LFound: TArray<string>;
  LPath, LName: string;
  LCount: Integer;
begin
  Result := nil;
  if not TDirectory.Exists(ADirectory) then
    Exit;
  LCount := 0;
  if AExtension = '/' then
    LFound := TDirectory.GetDirectories(ADirectory)
  else
    LFound := TDirectory.GetFiles(ADirectory);
  SetLength(Result, Length(LFound));
  for LPath in LFound do
  begin
    LName := ExtractFileName(ExcludeTrailingPathDelimiter(LPath));
    if (AExtension <> '/') and not LName.EndsWith(AExtension, True) then
      Continue;
    Result[LCount] := LName;
    Inc(LCount);
  end;
  SetLength(Result, LCount);
end;

function TGameDisk.OpenRead(const AFileName: string): TStream;
begin
  Result := nil;
  if not TFile.Exists(AFileName) then
    Exit;
  try
    Result := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  except
    on EFOpenError do
      Result := nil;
  end;
end;

function TGameDisk.FileTimestamp(const AFileName: string): Int64;
const
  // FILETIME counts 100 ns from 1601-01-01: the distance from 1970-01-01, and one second
  UNIX_EPOCH_FILE_TIME = 116444736000000000;
  FILE_TIMES_PER_SECOND = 10000000;
var
  LHandle: THandle;
  LWriteTime: TFileTime;
begin
  Result := 0;
  // st_mtime of Sys_FileTimeStamp, read from the FILETIME: TFile.GetLastWriteTimeUtc goes through the local time and
  // is one hour off in the hour repeated at the end of the daylight saving time
  LHandle := CreateFile(PChar(AFileName), FILE_READ_ATTRIBUTES, FILE_SHARE_READ or FILE_SHARE_WRITE or
    FILE_SHARE_DELETE, nil, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
  if LHandle = INVALID_HANDLE_VALUE then
    Exit;
  try
    if GetFileTime(LHandle, nil, nil, @LWriteTime) then
      Result := (Int64(LWriteTime) - UNIX_EPOCH_FILE_TIME) div FILE_TIMES_PER_SECOND;
  finally
    CloseHandle(LHandle);
  end;
end;

end.
