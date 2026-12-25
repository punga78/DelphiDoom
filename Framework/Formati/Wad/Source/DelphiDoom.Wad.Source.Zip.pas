{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - source: ZIP (PK3)                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Source.Zip;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.SysUtils, System.Classes, System.Zip, DelphiDoom.Wad.Types, DelphiDoom.Wad.Intf,
  DelphiDoom.Wad.Zip.Intf;

type
  /// <summary>
  ///   A ZIP (PK3): every file in it is a lump named by its path, upper case
  ///   with '/' as separator; folders are not lumps. It is also an IZipArchive (every entry as stored,
  ///   with CRC and size), which is what the file system of id Tech 4 reads for a PK4.
  /// </summary>
  TZipFileSource = class(TInterfacedObject, IWadSource, IZipArchive)
  strict private
    FName: string;
    FZip: TZipFile;
    FStream: TStream;
    FOwnsStream: Boolean;
    FEntries: TArray<TWadEntry>;
    FZipIndex: TArray<Integer>;
    procedure BuildEntries;
    procedure CheckArchiveIndex(AIndex: Integer);
  public
    /// <summary>Raises EWadException when AFileName is not a ZIP</summary>
    constructor Create(const AFileName: string); overload;
    /// <summary>
    ///   Reads the ZIP from a stream (a file of a disk that is not the real one, bytes in memory); the
    ///   stream must stay alive as long as the source, and is freed with it when AOwnsStream is True.
    ///   Raises EWadException when it is not a ZIP (the stream is freed too if it is owned)
    /// </summary>
    constructor Create(AStream: TStream; AOwnsStream: Boolean; const AName: string); overload;
    destructor Destroy; override;
    /// <summary>The name the archive was opened with</summary>
    function ArchiveName: string;
    /// <summary>Every entry as stored, folders included</summary>
    function ArchiveEntryCount: Integer;
    /// <summary>The name of an entry as stored; EWadException when out of range</summary>
    function ArchiveEntryName(AIndex: Integer): string;
    /// <summary>The CRC32 of an entry</summary>
    function ArchiveEntryCrc(AIndex: Integer): Cardinal;
    /// <summary>The uncompressed size of an entry</summary>
    function ArchiveEntrySize(AIndex: Integer): Int64;
    /// <summary>The bytes of an entry</summary>
    function ReadArchiveEntry(AIndex: Integer): TBytes;
    /// <summary>The name the source was opened with</summary>
    function GetName: string;
    /// <summary>Always Zip</summary>
    function GetKind: TWadSourceKind;
    /// <summary>The lumps: the entries that are not folders</summary>
    function GetCount: Integer;
    /// <summary>A lump; EWadException when out of range</summary>
    function GetEntry(AIndex: Integer): TWadEntry;
    /// <summary>The bytes of a lump</summary>
    function ReadEntry(AIndex: Integer): TBytes;
    /// <summary>The bytes of a lump into a buffer of its size</summary>
    procedure ReadEntryInto(AIndex: Integer; ADestination: Pointer);
  end;

implementation

uses
  DelphiDoom.Wad.Name;

const
  SNotAZip = '%s is not a ZIP file';
  SBadZipIndex = 'Lump %d does not exist in %s (it has %d)';

{ TZipFileSource }

constructor TZipFileSource.Create(const AFileName: string);
begin
  inherited Create;
  FName := AFileName;
  FZip := TZipFile.Create;
  try
    FZip.Open(AFileName, TZipMode.zmRead);
  except
    FreeAndNil(FZip);
    raise EWadException.CreateFmt(SNotAZip, [AFileName]);
  end;
  BuildEntries;
end;

constructor TZipFileSource.Create(AStream: TStream; AOwnsStream: Boolean; const AName: string);
begin
  inherited Create;
  FName := AName;
  FStream := AStream;
  FOwnsStream := AOwnsStream;
  FZip := TZipFile.Create;
  try
    FZip.Open(AStream, TZipMode.zmRead);
  except
    // the destructor, run by the failed constructor, frees the owned stream
    FreeAndNil(FZip);
    raise EWadException.CreateFmt(SNotAZip, [AName]);
  end;
  BuildEntries;
end;

procedure TZipFileSource.BuildEntries;
var
  LIndex, LCount: Integer;
  LName: string;
begin
  // TZipFile.FileNames and FileInfos build the whole array at every access: with them an archive of N files costs
  // N squared, so only the indexed properties FileName and FileInfo are used
  SetLength(FEntries, FZip.FileCount);
  SetLength(FZipIndex, FZip.FileCount);
  LCount := 0;
  for LIndex := 0 to FZip.FileCount - 1 do
  begin
    LName := StringReplace(FZip.FileName[LIndex], '\', '/', [rfReplaceAll]);
    if (LName = '') or (LName[Length(LName)] = '/') then
      Continue;
    FEntries[LCount].Name := TWadLumpName.UpperCase(LName);
    FEntries[LCount].Offset := 0;
    FEntries[LCount].Size := Integer(FZip.FileInfo[LIndex].UncompressedSize);
    FZipIndex[LCount] := LIndex;
    Inc(LCount);
  end;
  SetLength(FEntries, LCount);
  SetLength(FZipIndex, LCount);
end;

destructor TZipFileSource.Destroy;
begin
  FZip.Free;
  if FOwnsStream then
    FStream.Free;
  inherited Destroy;
end;

function TZipFileSource.ArchiveName: string;
begin
  Result := FName;
end;

function TZipFileSource.ArchiveEntryCount: Integer;
begin
  Result := FZip.FileCount;
end;

procedure TZipFileSource.CheckArchiveIndex(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= FZip.FileCount) then
    raise EWadException.CreateFmt(SBadZipIndex, [AIndex, FName, FZip.FileCount]);
end;

function TZipFileSource.ArchiveEntryName(AIndex: Integer): string;
begin
  CheckArchiveIndex(AIndex);
  Result := FZip.FileName[AIndex];
end;

function TZipFileSource.ArchiveEntryCrc(AIndex: Integer): Cardinal;
begin
  CheckArchiveIndex(AIndex);
  Result := FZip.FileInfo[AIndex].CRC32;
end;

function TZipFileSource.ArchiveEntrySize(AIndex: Integer): Int64;
begin
  CheckArchiveIndex(AIndex);
  Result := FZip.FileInfo[AIndex].UncompressedSize;
end;

function TZipFileSource.ReadArchiveEntry(AIndex: Integer): TBytes;
begin
  CheckArchiveIndex(AIndex);
  FZip.Read(AIndex, Result);
end;

function TZipFileSource.GetName: string;
begin
  Result := FName;
end;

function TZipFileSource.GetKind: TWadSourceKind;
begin
  Result := TWadSourceKind.Zip;
end;

function TZipFileSource.GetCount: Integer;
begin
  Result := Length(FEntries);
end;

function TZipFileSource.GetEntry(AIndex: Integer): TWadEntry;
begin
  if (AIndex < 0) or (AIndex >= Length(FEntries)) then
    raise EWadException.CreateFmt(SBadZipIndex, [AIndex, FName, Length(FEntries)]);
  Result := FEntries[AIndex];
end;

function TZipFileSource.ReadEntry(AIndex: Integer): TBytes;
begin
  GetEntry(AIndex);
  FZip.Read(FZipIndex[AIndex], Result);
end;

procedure TZipFileSource.ReadEntryInto(AIndex: Integer; ADestination: Pointer);
var
  LBytes: TBytes;
begin
  LBytes := ReadEntry(AIndex);
  if Length(LBytes) > 0 then
    Move(LBytes[0], ADestination^, Length(LBytes));
end;

end.
