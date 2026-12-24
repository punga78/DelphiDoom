{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the files of the mega textures (contract)      }
{                                                                              }
{  What idMegaTexture asks of fileSystem->OpenFileRead. Written for the        }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureFiles.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.MegaTextureFile.Intf;

type
  /// <summary>The file system as idMegaTexture::InitFromMegaFile opens a file</summary>
  ID3MegaTextureFiles = interface
    ['{A93D51C7-0E28-4B6F-8D14-5C2E7B90F6A1}']
    /// <summary>fileSystem->OpenFileRead: the file of the relative path, nil if there is none</summary>
    function OpenRead(const APath: AnsiString): ID3MegaTextureFile;
  end;

implementation

end.
