{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the files of a download on the disk    }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_SV_FOpenFileRead, FS_SV_FOpenFileWrite, FS_SV_Rename, FS_SV_FileExists).}
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.Download.DiskFiles;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Q3Host.Download.Intf;

type
  /// <summary>
  ///   IQ3DownloadFiles on the disk of the machine: reads below fs_homepath and then fs_basepath, writes below
  ///   fs_homepath. Differences from the C: a name that is not a plain relative path (a ".." or a ":", a backslash, a
  ///   leading slash, an empty name) is refused instead of being opened (FS_SV_FOpenFileRead of 1.32 opens any path,
  ///   a hole later versions closed); the cd path is not searched
  /// </summary>
  TQ3DownloadDiskFiles = class(TInterfacedObject, IQ3DownloadFiles)
  strict private
    FHomePath: string;
    FBasePath: string;
    class function IsPlainName(const AName: string): Boolean; static;
    function OsPath(const ARoot, AName: string): string;
  public
    /// <summary>fs_homepath and fs_basepath (the second can be empty or the same as the first)</summary>
    constructor Create(const AHomePath, ABasePath: string);
    /// <summary>IQ3DownloadFiles.OpenRead</summary>
    function OpenRead(const AName: string; out ASize: Int64): TStream;
    /// <summary>IQ3DownloadFiles.CreateTemporary</summary>
    function CreateTemporary(const ALocalName: string): TStream;
    /// <summary>IQ3DownloadFiles.TemporaryPath</summary>
    function TemporaryPath(const ALocalName: string): string;
    /// <summary>IQ3DownloadFiles.Exists</summary>
    function Exists(const ALocalName: string): Boolean;
    /// <summary>IQ3DownloadFiles.Commit</summary>
    function Commit(const ALocalName: string): Boolean;
    /// <summary>IQ3DownloadFiles.Discard</summary>
    procedure Discard(const ALocalName: string);
  end;

implementation

uses
  System.IOUtils;

const
  STemporaryExtension = '.tmp';

constructor TQ3DownloadDiskFiles.Create(const AHomePath, ABasePath: string);
begin
  inherited Create;
  FHomePath := AHomePath;
  FBasePath := ABasePath;
end;

class function TQ3DownloadDiskFiles.IsPlainName(const AName: string): Boolean;
begin
  Result := (AName <> '') and (Pos('..', AName) = 0) and (Pos(':', AName) = 0) and (Pos('\', AName) = 0) and
    (AName[1] <> '/');
end;

function TQ3DownloadDiskFiles.OsPath(const ARoot, AName: string): string;
begin
  Result := TPath.Combine(ARoot, StringReplace(AName, '/', PathDelim, [rfReplaceAll]));
end;

function TQ3DownloadDiskFiles.OpenRead(const AName: string; out ASize: Int64): TStream;
var
  LPath: string;
begin
  Result := nil;
  ASize := 0;
  if not IsPlainName(AName) then
    Exit;
  LPath := OsPath(FHomePath, AName);
  if not TFile.Exists(LPath) and (FBasePath <> '') then
    LPath := OsPath(FBasePath, AName);
  if not TFile.Exists(LPath) then
    Exit;
  try
    Result := TFileStream.Create(LPath, fmOpenRead or fmShareDenyNone);
  except
    on EFOpenError do
      Exit(nil);
  end;
  ASize := Result.Size;
end;

function TQ3DownloadDiskFiles.TemporaryPath(const ALocalName: string): string;
begin
  Result := OsPath(FHomePath, ALocalName + STemporaryExtension);
end;

function TQ3DownloadDiskFiles.CreateTemporary(const ALocalName: string): TStream;
var
  LPath: string;
begin
  Result := nil;
  if not IsPlainName(ALocalName) then
    Exit;
  LPath := TemporaryPath(ALocalName);
  try
    TDirectory.CreateDirectory(ExtractFilePath(LPath));
    Result := TFileStream.Create(LPath, fmCreate or fmShareDenyWrite);
  except
    on EInOutError do
      Exit(nil);
    on EFCreateError do
      Exit(nil);
  end;
end;

function TQ3DownloadDiskFiles.Exists(const ALocalName: string): Boolean;
begin
  Result := IsPlainName(ALocalName) and TFile.Exists(OsPath(FHomePath, ALocalName));
end;

function TQ3DownloadDiskFiles.Commit(const ALocalName: string): Boolean;
var
  LFrom, LTo: string;
begin
  Result := False;
  if not IsPlainName(ALocalName) then
    Exit;
  LFrom := TemporaryPath(ALocalName);
  LTo := OsPath(FHomePath, ALocalName);
  try
    if TFile.Exists(LTo) then
      TFile.Delete(LTo);
    TFile.Move(LFrom, LTo);
    Result := True;
  except
    on EInOutError do
      Result := False;
  end;
end;

procedure TQ3DownloadDiskFiles.Discard(const ALocalName: string);
var
  LPath: string;
begin
  if not IsPlainName(ALocalName) then
    Exit;
  LPath := TemporaryPath(ALocalName);
  if TFile.Exists(LPath) then
    try
      TFile.Delete(LPath);
    except
      on EInOutError do
        // a file that stays is only a ".tmp" the next download overwrites
        Exit;
    end;
end;

end.
