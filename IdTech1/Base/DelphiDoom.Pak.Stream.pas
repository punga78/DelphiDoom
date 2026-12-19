{******************************************************************************}
{                                                                              }
{  DelphiDoom: PAK - a stream on a file of the PAK file system                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}

unit DelphiDoom.Pak.Stream;

interface

uses
  d_delphi,
  DelphiDoom.Wad.Pak.Types,
  DelphiDoom.Pak.Intf,
  DelphiDoom.Pak.EntryReader;

type
  /// <summary>
  ///   A read only stream on a file of the PAK file system: a file on disk, or the bytes of an
  ///   entry read when it is opened. IOResult is not 0 when nothing was found. The old TPakStream
  ///   of w_pak, that now asks the file system it is given instead of the global manager
  /// </summary>
  TPakFileStream = class(TDStream)
  strict private
    FDiskFile: file;
    FReader: TPakEntryReader;
  public
    /// <summary>
    ///   Opens AFileName through AFileSystem.Locate: the resolver opens either a file on disk (kept in FDiskFile) or
    ///   a PAK entry reader, according to AMode, APreferred and ADirectory. IOResult is 0 when found and 1 otherwise.
    /// </summary>
    constructor Create(const AFileSystem: IPakFileSystem; const AFileName: string;
      AMode: TPakLookupMode; const APreferred: TArray<string>; const ADirectory: string); overload;
    /// <summary>
    ///   Opens the PAK entry number AIndex of AFileSystem. IOResult is 0 when the index is valid and the reader could
    ///   be created, 1 otherwise.
    /// </summary>
    constructor CreateEntry(const AFileSystem: IPakFileSystem; AIndex: Integer);
    destructor Destroy; override;
    function Read(var ABuffer; ACount: Integer): Integer; override;
    function Write(const ABuffer; ACount: Integer): Integer; override;
    function Seek(AOffset: Integer; AOrigin: Word): Integer; override;
    function Size: Integer; override;
    function Position: Integer; override;
  end;

implementation

uses
  i_system;

{ TPakFileStream }

constructor TPakFileStream.Create(const AFileSystem: IPakFileSystem; const AFileName: string;
  AMode: TPakLookupMode; const APreferred: TArray<string>; const ADirectory: string);
var
  LFound: Boolean;
begin
  inherited Create;
  OnBeginBusy := nil;
  OnEndBusy := nil;
  LFound := AFileSystem.Locate(AFileName, AMode, APreferred, ADirectory,
    function(const APath: string): Boolean
    begin
      Result := TDelphiRoutines.fopen(FDiskFile, APath, fOpenReadOnly);
    end,
    function(AIndex: Integer): Boolean
    begin
      FReader := AFileSystem.ReadEntry(AIndex);
      Result := Assigned(FReader);
    end);
  if LFound then
    FIOResult := 0
  else
    FIOResult := 1;
end;

constructor TPakFileStream.CreateEntry(const AFileSystem: IPakFileSystem; AIndex: Integer);
begin
  inherited Create;
  OnBeginBusy := nil;
  OnEndBusy := nil;
  if (AIndex >= 0) and (AIndex < AFileSystem.EntryCount) then
    FReader := AFileSystem.ReadEntry(AIndex);
  if Assigned(FReader) then
    FIOResult := 0
  else
    FIOResult := 1;
end;

destructor TPakFileStream.Destroy;
begin
  // as the old code, a stream that found nothing also closes its (never opened) file
  if Assigned(FReader) then
    FReader.Free
  else
  begin
    {$I-}
    Close(FDiskFile);
    {$I+}
    // clears the error of a file that was never opened (IOResult alone is the one of TDStream)
    System.IOResult;
  end;
  inherited;
end;

function TPakFileStream.Read(var ABuffer; ACount: Integer): Integer;
begin
  if Assigned(FReader) then
    Result := FReader.Read(ABuffer, ACount)
  else
  begin
    {$I-}
    BlockRead(FDiskFile, ABuffer, ACount, Result);
    {$I+}
  end;
  if System.IOResult <> 0 then
    Inc(FIOResult);
end;

function TPakFileStream.Write(const ABuffer; ACount: Integer): Integer;
begin
  I_Warning('TPakStream::Write(): Pak managment is read-only'#13#10);
  Inc(FIOResult);
  Result := 0;
end;

function TPakFileStream.Seek(AOffset: Integer; AOrigin: Word): Integer;
var
  LPosition: Integer;
  LDone: Boolean;
begin
  if AOrigin = sFromBeginning then
    LPosition := AOffset
  else if AOrigin = sFromCurrent then
    LPosition := Position + AOffset
  else
    // sFromEnd: the old code subtracted the offset from the size
    LPosition := Size - AOffset;

  if Assigned(FReader) then
    LDone := FReader.Seek(LPosition)
  else
  begin
    {$I-}
    System.Seek(FDiskFile, LPosition);
    {$I+}
    LDone := System.IOResult = 0;
  end;
  if not LDone then
    Inc(FIOResult);
  Result := LPosition;
end;

function TPakFileStream.Size: Integer;
begin
  if Assigned(FReader) then
    Result := FReader.Size
  else
  begin
    {$I-}
    Result := FileSize(FDiskFile);
    {$I+}
    if System.IOResult <> 0 then
      Result := 0;
  end;
end;

function TPakFileStream.Position: Integer;
begin
  if Assigned(FReader) then
    Result := FReader.Position
  else
    Result := FilePos(FDiskFile);
end;

end.
