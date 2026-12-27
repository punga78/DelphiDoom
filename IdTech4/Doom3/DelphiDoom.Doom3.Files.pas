{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the file system of the engine         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.Files;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.Console.CVar.Intf,
  DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Wad.Fs.Write.Intf, DelphiDoom.D3Host.Intf,
  DelphiDoom.D3Host.Lifecycle.Intf;

type
  /// <summary>
  ///   The file system of id Tech 4 (<c>Framework\Formati\Wad</c>: folders and PK4) behind the three contracts of the engine:
  ///   the one of idLib (maps, scripts, <c>exec</c>), the one of <c>idCommon</c> and its start and stop. <c>Init</c>
  ///   reads the folders from the cvars <c>fs_*</c> of the system given by <c>Attach</c>; before it nothing is found.
  /// </summary>
  TD3EngineFiles = class(TInterfacedObject, IIdLibFileSystem, ID3CommonFileSystem, ID3FileSystemSetup)
  strict private
    FCVars: ICVarSystem;
    FDisk: IGameDisk;
    FDiskWriter: IGameDiskWriter;
    FFileSystem: IGameFileSystem;
    FWriter: IGameFileWriter;
    function CVarText(const AName: AnsiString): string;
    function Settings: TGameFsSettings;
    function TryReadDisk(const AFileName: string; out AData: TBytes): Boolean;
  public
    /// <summary>Over the given disk; nothing is read before <c>Init</c></summary>
    constructor Create(const ADisk: IGameDisk; const ADiskWriter: IGameDiskWriter);
    /// <summary>The cvars of the folders (the console is made after the file system it reads from)</summary>
    procedure Attach(const ACVars: ICVarSystem);
    /// <summary>The file system after <c>Init</c> (nil before and after <c>Shutdown</c>)</summary>
    property FileSystem: IGameFileSystem read FFileSystem;
    { IIdLibFileSystem }
    /// <summary>A file of the search list, or of the disk for an OS path</summary>
    function TryReadFile(const AName: AnsiString; const AIsOsPath: Boolean; out AFile: TIdLibFileData): Boolean;
    /// <summary>Writes a file of the save path</summary>
    function WriteFile(const AName: AnsiString; const AData: TBytes): Boolean;
    { ID3CommonFileSystem }
    /// <summary>The search list is built</summary>
    function IsInitialized: Boolean;
    /// <summary>A file of the save path to write; nil if it cannot be opened</summary>
    function OpenFileWrite(const AName, APath: AnsiString): ID3CommonFile;
    /// <summary>A file of the search list; nil if it does not exist</summary>
    function OpenFileRead(const AName: AnsiString): ID3CommonFile;
    /// <summary>Flushes the file, which closes with its last reference</summary>
    procedure CloseFile(const AFile: ID3CommonFile);
    { ID3FileSystemSetup }
    /// <summary><c>idFileSystem::Init</c></summary>
    procedure Init;
    /// <summary><c>idFileSystem::Shutdown</c></summary>
    procedure Shutdown(const AReloading: Boolean);
    /// <summary>A file by its OS path; nil if it does not exist</summary>
    function OpenExplicitFileRead(const AOSPath: AnsiString): ID3CommonFile;
    /// <summary>The OS path under the folder of the given cvar</summary>
    function RelativePathToOSPath(const ARelativePath, ABasePath: AnsiString): AnsiString;
    { the files of the saves }
    /// <summary>idFileSystem::ListFiles of a relative folder (folders and paks); empty before <c>Init</c></summary>
    function ListFiles(const AFolder, AExtension: AnsiString): TArray<AnsiString>;
    /// <summary>The timestamp of a file of the search list (seconds since 1970, UTC); 0 when it is not there</summary>
    function FileTimestamp(const AName: AnsiString): Int64;
    /// <summary>A file of the search list is there</summary>
    function FileExists(const AName: AnsiString): Boolean;
    /// <summary>idFileSystem::RemoveFile: from the dev path and the save path; nothing before <c>Init</c></summary>
    procedure RemoveFile(const AName: AnsiString);
  end;

implementation

uses
  DelphiDoom.Console.CVar.Variable, DelphiDoom.Wad.Fs.Factory, DelphiDoom.Doom3.EngineFile;

const
  SSavePath = 'fs_savepath';

constructor TD3EngineFiles.Create(const ADisk: IGameDisk; const ADiskWriter: IGameDiskWriter);
begin
  inherited Create;
  FDisk := ADisk;
  FDiskWriter := ADiskWriter;
end;

procedure TD3EngineFiles.Attach(const ACVars: ICVarSystem);
begin
  FCVars := ACVars;
end;

function TD3EngineFiles.CVarText(const AName: AnsiString): string;
var
  LVariable: TCVar;
begin
  Result := '';
  if not Assigned(FCVars) then
    Exit;
  LVariable := FCVars.Find(AName);
  if Assigned(LVariable) then
    Result := string(LVariable.GetString);
end;

function TD3EngineFiles.Settings: TGameFsSettings;
begin
  Result := Default(TGameFsSettings);
  Result.BasePath := CVarText('fs_basepath');
  Result.SavePath := CVarText(SSavePath);
  Result.CdPath := CVarText('fs_cdpath');
  Result.DevPath := CVarText('fs_devpath');
  Result.Game := CVarText('fs_game');
  Result.GameBase := CVarText('fs_game_base');
end;

procedure TD3EngineFiles.Init;
var
  LSettings: TGameFsSettings;
begin
  LSettings := Settings;
  FFileSystem := TGameFileSystemFactory.CreateWithDisk(FDisk, LSettings);
  FFileSystem.Startup;
  FWriter := TGameFileSystemFactory.CreateWriterWithDisk(FDiskWriter, FFileSystem, LSettings);
end;

procedure TD3EngineFiles.Shutdown(const AReloading: Boolean);
begin
  FWriter := nil;
  if Assigned(FFileSystem) then
    FFileSystem.Shutdown;
  FFileSystem := nil;
end;

function TD3EngineFiles.IsInitialized: Boolean;
begin
  Result := Assigned(FFileSystem) and FFileSystem.IsInitialized;
end;

function TD3EngineFiles.TryReadDisk(const AFileName: string; out AData: TBytes): Boolean;
var
  LStream: TStream;
begin
  AData := nil;
  LStream := FDisk.OpenRead(AFileName);
  if not Assigned(LStream) then
    Exit(False);
  try
    SetLength(AData, LStream.Size);
    if Length(AData) > 0 then
      LStream.ReadBuffer(AData[0], Length(AData));
  finally
    LStream.Free;
  end;
  Result := True;
end;

function TD3EngineFiles.TryReadFile(const AName: AnsiString; const AIsOsPath: Boolean;
  out AFile: TIdLibFileData): Boolean;
var
  LFile: IGameFile;
begin
  AFile := Default(TIdLibFileData);
  if AIsOsPath then
  begin
    Result := TryReadDisk(string(AName), AFile.Data);
    if Result then
    begin
      AFile.FullPath := AName;
      AFile.Timestamp := FDisk.FileTimestamp(string(AName));
    end;
    Exit;
  end;
  if not IsInitialized then
    Exit(False);
  LFile := FFileSystem.OpenFileRead(string(AName));
  Result := Assigned(LFile);
  if Result then
  begin
    AFile.Data := LFile.ReadAll;
    AFile.FullPath := AnsiString(LFile.FullPath);
    AFile.Timestamp := LFile.Timestamp;
  end;
end;

function TD3EngineFiles.WriteFile(const AName: AnsiString; const AData: TBytes): Boolean;
begin
  Result := Assigned(FWriter) and (FWriter.WriteFile(string(AName), AData) >= 0);
end;

function TD3EngineFiles.OpenFileWrite(const AName, APath: AnsiString): ID3CommonFile;
var
  LFile: IGameWriteFile;
begin
  Result := nil;
  if not Assigned(FWriter) then
    Exit;
  // the only base the host library names is fs_savepath, which is also the default
  LFile := FWriter.OpenFileWrite(string(AName), TGameWriteBase.SavePath);
  if Assigned(LFile) then
    Result := TD3EngineFile.CreateForWriting(LFile);
end;

function TD3EngineFiles.OpenFileRead(const AName: AnsiString): ID3CommonFile;
var
  LData: TIdLibFileData;
begin
  Result := nil;
  if TryReadFile(AName, False, LData) then
    Result := TD3EngineFile.CreateForReading(LData.Data);
end;

procedure TD3EngineFiles.CloseFile(const AFile: ID3CommonFile);
begin
  // the file closes itself when the last reference goes
  if Assigned(AFile) then
    AFile.Flush;
end;

function TD3EngineFiles.OpenExplicitFileRead(const AOSPath: AnsiString): ID3CommonFile;
var
  LData: TBytes;
begin
  Result := nil;
  if TryReadDisk(string(AOSPath), LData) then
    Result := TD3EngineFile.CreateForReading(LData);
end;

function TD3EngineFiles.RelativePathToOSPath(const ARelativePath, ABasePath: AnsiString): AnsiString;
begin
  if Assigned(FWriter) and (ABasePath = SSavePath) then
    Result := AnsiString(FWriter.RelativePathToOSPath(string(ARelativePath), TGameWriteBase.SavePath))
  else
    Result := AnsiString(TPath.Combine(CVarText(ABasePath), string(ARelativePath)));
end;

function TD3EngineFiles.ListFiles(const AFolder, AExtension: AnsiString): TArray<AnsiString>;
var
  LNames: TArray<string>;
  LIndex: Integer;
begin
  Result := nil;
  if not IsInitialized then
    Exit;
  LNames := FFileSystem.ListFiles(string(AFolder), string(AExtension));
  SetLength(Result, Length(LNames));
  for LIndex := 0 to High(LNames) do
    Result[LIndex] := AnsiString(LNames[LIndex]);
end;

function TD3EngineFiles.FileTimestamp(const AName: AnsiString): Int64;
var
  LFile: IGameFile;
begin
  Result := 0;
  if not IsInitialized then
    Exit;
  LFile := FFileSystem.OpenFileRead(string(AName));
  if Assigned(LFile) then
    Result := LFile.Timestamp;
end;

function TD3EngineFiles.FileExists(const AName: AnsiString): Boolean;
begin
  Result := IsInitialized and Assigned(FFileSystem.OpenFileRead(string(AName)));
end;

procedure TD3EngineFiles.RemoveFile(const AName: AnsiString);
begin
  if Assigned(FWriter) then
    FWriter.RemoveFile(string(AName));
end;

end.
