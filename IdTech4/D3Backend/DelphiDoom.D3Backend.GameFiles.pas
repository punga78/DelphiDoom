{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the files of the game for the renderer         }
{                                                                              }
{  fileSystem->ReadFile as the loading of the ARB programs (glprogs/) and of   }
{  the images (R_LoadImage) asks for it, on the file system of id Tech 4 (the  }
{  folders and the pk4 of the game, slice 9 of docs\DOOM3_BACKEND_ARB2.md).    }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GameFiles;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Texture.IdImage.Intf,
  DelphiDoom.D3Backend.ProgramSource.Intf;

type
  /// <summary>
  ///   The files of the game for the programs (ID3ProgramSource) and for the images (IIdImageSource): a relative path
  ///   with '/' read from the folders and the packs of the game, as it is
  /// </summary>
  TD3BackendGameFiles = class(TInterfacedObject, ID3ProgramSource, IIdImageSource)
  strict private
    FFiles: IIdLibFileSystem;
  public
    /// <summary>Over the file system of the engine; EArgumentNilException if it is nil</summary>
    constructor Create(const AFiles: IIdLibFileSystem);
    /// <summary>The bytes of a file of glprogs/; False if there is no such file</summary>
    function ReadFile(const APath: AnsiString; out AData: TBytes): Boolean; overload;
    /// <summary>
    ///   The bytes and the time of an image file; False (and ID_IMAGE_NO_TIMESTAMP) if there is no such file
    /// </summary>
    function ReadFile(const AName: string; out ABytes: TBytes; out ATimestamp: Int64): Boolean; overload;
  end;

implementation

uses
  DelphiDoom.IdLib.IdLibFileData;

resourcestring
  SGameFilesNil = 'The files of the renderer need the file system of the engine';

{ TD3BackendGameFiles }

constructor TD3BackendGameFiles.Create(const AFiles: IIdLibFileSystem);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create(SGameFilesNil);
  FFiles := AFiles;
end;

function TD3BackendGameFiles.ReadFile(const APath: AnsiString; out AData: TBytes): Boolean;
var
  LFile: TIdLibFileData;
begin
  Result := FFiles.TryReadFile(APath, False, LFile);
  if Result then
    AData := LFile.Data
  else
    AData := nil;
end;

function TD3BackendGameFiles.ReadFile(const AName: string; out ABytes: TBytes; out ATimestamp: Int64): Boolean;
var
  LFile: TIdLibFileData;
begin
  Result := FFiles.TryReadFile(AnsiString(AName), False, LFile);
  if Result then
  begin
    ABytes := LFile.Data;
    ATimestamp := LFile.Timestamp;
  end
  else
  begin
    ABytes := nil;
    ATimestamp := ID_IMAGE_NO_TIMESTAMP;
  end;
end;

end.
