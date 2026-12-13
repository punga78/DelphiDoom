{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the files of the sounds (FS_ReadFile)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Sound.PakFiles;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.Audio.Q3.Intf, DelphiDoom.Wad.Fs.Intf;

type
  /// <summary>IQ3SoundFileSource on the file system of the game (folders and paks)</summary>
  TQ3PakSoundFiles = class(TInterfacedObject, IQ3SoundFileSource)
  strict private
    FFiles: IGameFileSystem;
  public
    /// <summary>The file system, already started</summary>
    constructor Create(const AFiles: IGameFileSystem);
    /// <inheritdoc/>
    function ReadFile(const AName: string; out ABytes: TBytes): Boolean;
  end;

implementation

{ TQ3PakSoundFiles }

constructor TQ3PakSoundFiles.Create(const AFiles: IGameFileSystem);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  FFiles := AFiles;
end;

function TQ3PakSoundFiles.ReadFile(const AName: string; out ABytes: TBytes): Boolean;
begin
  Result := FFiles.ReadFile(AName, ABytes);
end;

end.
