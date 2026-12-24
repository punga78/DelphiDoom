{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the loading of the mega textures (contract)    }
{                                                                              }
{  How a material makes the idMegaTexture of a megaTexture stage. Written for  }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureLoader.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.MegaTexture.Intf;

type
  /// <summary>How a material makes the idMegaTexture of a megaTexture stage</summary>
  ID3MegaTextureLoader = interface
    ['{E7A40C2B-3F86-4D19-A5B1-08C9D6E27F43}']
    /// <summary>
    ///   new idMegaTexture and InitFromMegaFile( AFileBase ): the mega texture of megaTextures/AFileBase (extension
    ///   replaced by .mega), nil if the file is missing or its header is bad (the original prints why and puts the
    ///   material in default)
    /// </summary>
    function Load(const AFileBase: AnsiString): ID3MegaTexture;
  end;

implementation

end.
