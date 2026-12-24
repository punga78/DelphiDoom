{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the file of a mega texture (contract)          }
{                                                                              }
{  What idMegaTexture asks of the idFile it keeps open: read some bytes at a    }
{  position. Written for the repository.                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureFile.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>An open .mega file (the fileHandle of idMegaTexture)</summary>
  ID3MegaTextureFile = interface
    ['{6B0E2F93-4C71-4D85-A2E6-93F1C08B5D27}']
    /// <summary>
    ///   Seek( AOffset, FS_SEEK_SET ) then Read( ABuffer, ACount ): the bytes read, fewer than ACount (even 0) at the
    ///   end of the file; the rest of the buffer is left as it is
    /// </summary>
    function ReadAt(const AOffset: Int64; var ABuffer; const ACount: Integer): Integer;
  end;

implementation

end.
