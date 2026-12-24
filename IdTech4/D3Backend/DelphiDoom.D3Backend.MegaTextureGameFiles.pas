{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the mega texture files of the game             }
{                                                                              }
{  ID3MegaTextureFiles over the file system of the engine. Written for the     }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureGameFiles;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.D3Backend.MegaTextureFile.Intf,
  DelphiDoom.D3Backend.MegaTextureFiles.Intf;

type
  /// <summary>
  ///   The .mega files of the folders and packs of the game. The file system of the engine reads a whole file, so
  ///   the file is kept in memory (the original reads the tiles from the open file); no data of Doom 3 has a mega
  ///   texture
  /// </summary>
  TD3MegaTextureGameFiles = class(TInterfacedObject, ID3MegaTextureFiles)
  strict private
    FFiles: IIdLibFileSystem;
  public
    /// <summary>Over the file system of the engine; EArgumentNilException if it is nil</summary>
    constructor Create(const AFiles: IIdLibFileSystem);
    /// <summary>The file of the relative path, nil if the file system has none</summary>
    function OpenRead(const APath: AnsiString): ID3MegaTextureFile;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.IdLib.IdLibFileData,
  DelphiDoom.D3Backend.MegaTextureMemoryFile;

resourcestring
  SMegaGameFilesNil = 'The mega texture files need the file system of the engine';

{ TD3MegaTextureGameFiles }

constructor TD3MegaTextureGameFiles.Create(const AFiles: IIdLibFileSystem);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create(SMegaGameFilesNil);
  FFiles := AFiles;
end;

function TD3MegaTextureGameFiles.OpenRead(const APath: AnsiString): ID3MegaTextureFile;
var
  LFile: TIdLibFileData;
begin
  if FFiles.TryReadFile(APath, False, LFile) then
    Result := TD3MegaTextureMemoryFile.Create(LFile.Data)
  else
    Result := nil;
end;

end.
