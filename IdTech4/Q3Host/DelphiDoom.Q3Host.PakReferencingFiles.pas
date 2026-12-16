{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - a file system that notes its reads     }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): files.c         }
{  (FS_FOpenFileRead marks the pak a file was read from). Copyright (C)        }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PakReferencingFiles;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Q3Host.Pak.Intf;

type
  /// <summary>
  ///   IGameFileSystem around another one: it does what the inner one does, and every file it finds (OpenFileRead,
  ///   ReadFile, FileLength) is told to IQ3PakChecksums, which marks the pak as referenced. The whole program reads
  ///   its files through it, so the paks a client references are the ones it really used. The calls that do not read
  ///   a file go straight to the inner file system
  /// </summary>
  TQ3ReferencingFileSystem = class(TInterfacedObject, IGameFileSystem)
  strict private
    FInner: IGameFileSystem;
    FPaks: IQ3PakChecksums;
  public
    /// <summary>EArgumentNilException when a parameter is nil</summary>
    constructor Create(const AInner: IGameFileSystem; const APaks: IQ3PakChecksums);
    /// <summary>IGameFileSystem.Startup of the inner file system</summary>
    procedure Startup;
    /// <summary>IGameFileSystem.Restart of the inner file system</summary>
    procedure Restart;
    /// <summary>IGameFileSystem.Shutdown of the inner file system</summary>
    procedure Shutdown;
    /// <summary>IGameFileSystem.IsInitialized of the inner file system</summary>
    function IsInitialized: Boolean;
    /// <summary>The file of the inner file system; one that is found marks its pak as referenced</summary>
    function OpenFileRead(const ARelativePath: string;
      AFlags: TGameSearchFlags = [TGameSearchFlag.SearchDirs, TGameSearchFlag.SearchPaks];
      const AGameDir: string = ''): IGameFile;
    /// <summary>The bytes of a file; one that is found marks its pak as referenced</summary>
    function ReadFile(const ARelativePath: string; out AData: TBytes): Boolean;
    /// <summary>The length of a file, -1 when it is not there; one that is found marks its pak as referenced</summary>
    function FileLength(const ARelativePath: string): Integer;
    /// <summary>IGameFileSystem.FileIsInPak of the inner file system (FS_FileIsInPAK references nothing)</summary>
    function FileIsInPak(const ARelativePath: string): Boolean;
    /// <summary>IGameFileSystem.ListFiles of the inner file system</summary>
    function ListFiles(const ARelativePath, AExtension: string; ASort: Boolean = False;
      AFullRelativePath: Boolean = False; const AGameDir: string = ''): TArray<string>;
    /// <summary>IGameFileSystem.ListFilesTree of the inner file system</summary>
    function ListFilesTree(const ARelativePath, AExtension: string; ASort: Boolean = False;
      const AGameDir: string = ''): TArray<string>;
    /// <summary>IGameFileSystem.SearchPaths of the inner file system</summary>
    function SearchPaths: TArray<TGameSearchPath>;
    /// <summary>IGameFileSystem.PackChecksums of the inner file system</summary>
    function PackChecksums: TArray<Cardinal>;
    /// <summary>IGameFileSystem.AddonPackFileNames of the inner file system</summary>
    function AddonPackFileNames: TArray<string>;
  end;

implementation

constructor TQ3ReferencingFileSystem.Create(const AInner: IGameFileSystem; const APaks: IQ3PakChecksums);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create('AInner');
  if not Assigned(APaks) then
    raise EArgumentNilException.Create('APaks');
  FInner := AInner;
  FPaks := APaks;
end;

procedure TQ3ReferencingFileSystem.Startup;
begin
  FInner.Startup;
end;

procedure TQ3ReferencingFileSystem.Restart;
begin
  FInner.Restart;
end;

procedure TQ3ReferencingFileSystem.Shutdown;
begin
  FInner.Shutdown;
end;

function TQ3ReferencingFileSystem.IsInitialized: Boolean;
begin
  Result := FInner.IsInitialized;
end;

function TQ3ReferencingFileSystem.OpenFileRead(const ARelativePath: string; AFlags: TGameSearchFlags;
  const AGameDir: string): IGameFile;
begin
  Result := FInner.OpenFileRead(ARelativePath, AFlags, AGameDir);
  if Assigned(Result) then
    FPaks.NoteFileRead(AnsiString(ARelativePath), Result.Pack);
end;

function TQ3ReferencingFileSystem.ReadFile(const ARelativePath: string; out AData: TBytes): Boolean;
var
  LFile: IGameFile;
begin
  // an empty name is the error of the inner file system
  if ARelativePath = '' then
    Exit(FInner.ReadFile(ARelativePath, AData));
  LFile := OpenFileRead(ARelativePath);
  Result := Assigned(LFile);
  if Result then
    AData := LFile.ReadAll
  else
    AData := nil;
end;

function TQ3ReferencingFileSystem.FileLength(const ARelativePath: string): Integer;
var
  LFile: IGameFile;
begin
  Result := -1;
  LFile := OpenFileRead(ARelativePath);
  if Assigned(LFile) then
    Result := LFile.Length;
end;

function TQ3ReferencingFileSystem.FileIsInPak(const ARelativePath: string): Boolean;
begin
  Result := FInner.FileIsInPak(ARelativePath);
end;

function TQ3ReferencingFileSystem.ListFiles(const ARelativePath, AExtension: string; ASort: Boolean;
  AFullRelativePath: Boolean; const AGameDir: string): TArray<string>;
begin
  Result := FInner.ListFiles(ARelativePath, AExtension, ASort, AFullRelativePath, AGameDir);
end;

function TQ3ReferencingFileSystem.ListFilesTree(const ARelativePath, AExtension: string; ASort: Boolean;
  const AGameDir: string): TArray<string>;
begin
  Result := FInner.ListFilesTree(ARelativePath, AExtension, ASort, AGameDir);
end;

function TQ3ReferencingFileSystem.SearchPaths: TArray<TGameSearchPath>;
begin
  Result := FInner.SearchPaths;
end;

function TQ3ReferencingFileSystem.PackChecksums: TArray<Cardinal>;
begin
  Result := FInner.PackChecksums;
end;

function TQ3ReferencingFileSystem.AddonPackFileNames: TArray<string>;
begin
  Result := FInner.AddonPackFileNames;
end;

end.
