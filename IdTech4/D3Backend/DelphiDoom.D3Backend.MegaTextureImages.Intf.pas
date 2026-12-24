{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the images of the mega textures (contract)     }
{                                                                              }
{  The images of globalImages that idMegaTexture binds and makes. Written for  }
{  the repository.                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.MegaTextureImages.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.GeneratedImage.Intf;

type
  /// <summary>The images of the mega textures: three built in ones and the image of every level</summary>
  ID3MegaTextureImages = interface
    ['{8E1B6D35-A2F9-4C07-9D48-B35F0E7A21C6}']
    /// <summary>globalImages->borderClampImage (_borderClamp): the mask of the levels, on unit 0</summary>
    function BorderClampImage: ID3BackendImage;
    /// <summary>globalImages->whiteImage (_white): an unused unit, and r_showMegaTexture</summary>
    function WhiteImage: ID3BackendImage;
    /// <summary>globalImages->blackImage (_black): r_showMegaTexture</summary>
    function BlackImage: ID3BackendImage;
    /// <summary>
    ///   globalImages->ImageFromFunction( AName, AGenerator ): the image of a level (the existing image of the name, or
    ///   a new one with the generator)
    /// </summary>
    function LevelImage(const AName: AnsiString; const AGenerator: TD3ImageGenerator): ID3BackendImage;
  end;

implementation

end.
