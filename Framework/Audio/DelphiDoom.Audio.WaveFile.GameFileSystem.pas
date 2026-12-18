{******************************************************************************}
{                                                                              }
{  DelphiDoom: audio library - wave file system on the file system of Wad      }
{                                                                              }
{  Written for this repository (GPL v2 or later); the contract it fills is     }
{  that of idFileSystem as idWaveFile uses it.                                 }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Audio.WaveFile.GameFileSystem;

interface

uses
  System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Audio.WaveFile.Intf;

type
  /// <summary>
  ///   <c>IWaveFileSystem</c> on <c>IGameFileSystem</c>: the search list of folders and paks. The file system must
  ///   be started (before <c>Startup</c> it raises <c>EGameFsException</c>)
  /// </summary>
  TWaveGameFileSystem = class(TInterfacedObject, IWaveFileSystem)
  strict private
    FFileSystem: IGameFileSystem;
  public
    /// <summary>AFileSystem is the search list of folders and paks of the game; it must be started before the other methods are used</summary>
    constructor Create(const AFileSystem: IGameFileSystem);
    /// <summary>The length in bytes of the file found in the search list, as the game file system reports it</summary>
    function FileLength(const AName: string): Integer;
    /// <summary>Reads the whole file from the search list into AData; false if it is not found or cannot be read</summary>
    function TryReadFile(const AName: string; out AData: TBytes): Boolean;
    /// <summary>The time stamp of the file in the search list, 0 if it cannot be opened</summary>
    function Timestamp(const AName: string): Int64;
  end;

implementation

{ TWaveGameFileSystem }

constructor TWaveGameFileSystem.Create(const AFileSystem: IGameFileSystem);
begin
  inherited Create;
  FFileSystem := AFileSystem;
end;

function TWaveGameFileSystem.FileLength(const AName: string): Integer;
begin
  Result := FFileSystem.FileLength(AName);
end;

function TWaveGameFileSystem.TryReadFile(const AName: string; out AData: TBytes): Boolean;
begin
  Result := FFileSystem.ReadFile(AName, AData);
end;

function TWaveGameFileSystem.Timestamp(const AName: string): Int64;
var
  LFile: IGameFile;
begin
  LFile := FFileSystem.OpenFileRead(AName);
  if Assigned(LFile) then
    Result := LFile.Timestamp
  else
    Result := 0;
end;

end.
