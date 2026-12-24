{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the files of the sound cache          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SoundFiles;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Audio.WaveFile.Intf,
  DelphiDoom.Doom3.Files;

type
  /// <summary>
  ///   <c>IWaveFileSystem</c> of the sound cache over the files of the engine, asked for at every call: the cache is
  ///   made with the engine, before the file system starts (and the declarations that load samples with it). Before
  ///   <c>Init</c> and after <c>Shutdown</c> of the files there is no file
  /// </summary>
  TD3SoundFiles = class(TInterfacedObject, IWaveFileSystem)
  strict private
    FFiles: TD3EngineFiles;
    FFilesRef: IIdLibFileSystem;
  public
    /// <summary>Over the files of the engine (kept alive; raises <c>EArgumentNilException</c> if nil)</summary>
    constructor Create(const AFiles: TD3EngineFiles);
    /// <summary>The length of a file in bytes, -1 if there is none</summary>
    function FileLength(const AName: string): Integer;
    /// <summary>The bytes of a file; false if there is none</summary>
    function TryReadFile(const AName: string; out AData: TBytes): Boolean;
    /// <summary>The time stamp of a file, 0 if there is none</summary>
    function Timestamp(const AName: string): Int64;
  end;

implementation

const
  SFilesNil = 'AFiles';

{ TD3SoundFiles }

constructor TD3SoundFiles.Create(const AFiles: TD3EngineFiles);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create(SFilesNil);
  FFiles := AFiles;
  FFilesRef := AFiles;
end;

function TD3SoundFiles.FileLength(const AName: string): Integer;
var
  LFileSystem: IGameFileSystem;
begin
  LFileSystem := FFiles.FileSystem;
  if Assigned(LFileSystem) then
    Result := LFileSystem.FileLength(AName)
  else
    Result := -1;
end;

function TD3SoundFiles.TryReadFile(const AName: string; out AData: TBytes): Boolean;
var
  LFileSystem: IGameFileSystem;
begin
  AData := nil;
  LFileSystem := FFiles.FileSystem;
  Result := Assigned(LFileSystem) and LFileSystem.ReadFile(AName, AData);
end;

function TD3SoundFiles.Timestamp(const AName: string): Int64;
var
  LFileSystem: IGameFileSystem;
  LFile: IGameFile;
begin
  Result := 0;
  LFileSystem := FFiles.FileSystem;
  if not Assigned(LFileSystem) then
    Exit;
  LFile := LFileSystem.OpenFileRead(AName);
  if Assigned(LFile) then
    Result := LFile.Timestamp;
end;

end.
