{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the ban file of an ioquake3 server on  }
{  the disk                                                                    }
{                                                                              }
{  FS_BaseDir_FOpenFileRead and FS_BaseDir_FOpenFileWrite_HomeState            }
{  (code/qcommon/files.c) of ioquake3 for the ban file: read below the home    }
{  path and then below the base path, written below the home path. Based on    }
{  the ioquake3 source code (https://ioquake3.org). Copyright (C) 1999-2005    }
{  Id Software, Inc. and the ioquake3 contributors. Licensed under the GNU     }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.ServerBans.DiskFile;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.Intf, DelphiDoom.Q3Host.ServerBans.Intf;

type
  /// <summary>
  ///   The ban file below fs_homepath (read and written) and below fs_basepath (read only). The path of the bans is
  ///   "game folder/sv_banFile"; a path with ".." or ':' or that starts with a slash is refused, as the writer of the
  ///   program refuses it (the C builds the path without a check)
  /// </summary>
  TQ3BanDiskFile = class(TInterfacedObject, IQ3BanFile)
  strict private
    FHomePath: string;
    FBasePath: string;
    FPrint: IQ3HostConsole;
    class function IsSafe(const APath: AnsiString): Boolean; static;
  public
    /// <summary>AHomePath must not be empty (EArgumentException); ABasePath may be empty, APrint may be nil</summary>
    constructor Create(const AHomePath, ABasePath: string; const APrint: IQ3HostConsole);
    /// <summary>IQ3BanFile.Read</summary>
    function Read(const APath: AnsiString; out AData: TBytes): Boolean;
    /// <summary>IQ3BanFile.Write</summary>
    function Write(const APath: AnsiString; const AData: TBytes): Boolean;
  end;

implementation

uses
  System.Classes, System.IOUtils;

resourcestring
  SNoHomePath = 'The ban file needs a folder to be written in';
  SNotWritten = '%s was not written: %s';
  SNotRead = '%s was not read: %s';

constructor TQ3BanDiskFile.Create(const AHomePath, ABasePath: string; const APrint: IQ3HostConsole);
begin
  inherited Create;
  if AHomePath = '' then
    raise EArgumentException.Create(SNoHomePath);
  FHomePath := AHomePath;
  FBasePath := ABasePath;
  FPrint := APrint;
end;

class function TQ3BanDiskFile.IsSafe(const APath: AnsiString): Boolean;
begin
  Result := (APath <> '') and (Pos(AnsiString('..'), APath) = 0) and (Pos(AnsiChar(':'), APath) = 0) and
    not (APath[1] in ['/', '\']);
end;

function TQ3BanDiskFile.Read(const APath: AnsiString; out AData: TBytes): Boolean;
var
  LPath: string;
begin
  AData := nil;
  if not IsSafe(APath) then
    Exit(False);
  LPath := TPath.Combine(FHomePath, string(APath));
  if not TFile.Exists(LPath) and (FBasePath <> '') then
    LPath := TPath.Combine(FBasePath, string(APath));
  if not TFile.Exists(LPath) then
    Exit(False);
  try
    AData := TFile.ReadAllBytes(LPath);
    Result := True;
  except
    on E: EStreamError do
    begin
      if Assigned(FPrint) then
        FPrint.Print(AnsiString(Format(SNotRead, [string(APath), E.Message]) + #10));
      Result := False;
    end;
  end;
end;

function TQ3BanDiskFile.Write(const APath: AnsiString; const AData: TBytes): Boolean;
var
  LPath: string;
begin
  if not IsSafe(APath) then
    Exit(False);
  LPath := TPath.Combine(FHomePath, string(APath));
  try
    TDirectory.CreateDirectory(TPath.GetDirectoryName(LPath));
    TFile.WriteAllBytes(LPath, AData);
    Result := True;
  except
    on E: Exception do
    begin
      if not ((E is EStreamError) or (E is EInOutError)) then
        raise;
      if Assigned(FPrint) then
        FPrint.Print(AnsiString(Format(SNotWritten, [string(APath), E.Message]) + #10));
      Result := False;
    end;
  end;
end;

end.
