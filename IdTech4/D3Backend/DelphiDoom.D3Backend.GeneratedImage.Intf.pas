{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - an image that is given its pixels (contract)   }
{                                                                              }
{  What the generator functions of Image_init.cpp ask of idImage: the pixels   }
{  of a 2D or a cube image, or the default image. A generator is also how the  }
{  pixels of a file reach the image (the loading of the files is outside of    }
{  this contract). Written for the repository.                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GeneratedImage.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types;

type
  /// <summary>The upload side of idImage: GenerateImage, GenerateCubeImage and MakeDefault</summary>
  ID3GeneratedImage = interface
    ['{C3E81F25-6A4D-4B79-8D02-9F5B17E4A6C3}']
    /// <summary>
    ///   idImage::GenerateImage: APixels are AWidth x AHeight pixels of 4 bytes (R, G, B, A, bottom line first), a
    ///   power of two on both sides; the texture is made, bound on the current unit, given its mip maps, its filter
    ///   and its wrap
    /// </summary>
    procedure GenerateImage(const APixels: TBytes; const AWidth, AHeight: Integer;
      const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ARepeat: TMaterialTextureRepeat;
      const ADepth: TMaterialTextureDepth);
    /// <summary>
    ///   idImage::GenerateCubeImage: six square faces of ASize x ASize pixels (positive x, negative x, positive y,
    ///   negative y, positive z, negative z)
    /// </summary>
    procedure GenerateCubeImage(const AFaces: array of TBytes; const ASize: Integer;
      const AFilter: TMaterialTextureFilter; const AAllowDownSize: Boolean; const ADepth: TMaterialTextureDepth);
    /// <summary>idImage::MakeDefault: a black square, or a grey one with a white border with com_developer</summary>
    procedure MakeDefault;
  end;

  /// <summary>
  ///   The generatorFunction of an image: called the first time the image is bound without a texture
  ///   (ActuallyLoadImage), it gives the pixels to the image
  /// </summary>
  TD3ImageGenerator = reference to procedure(const AImage: ID3GeneratedImage);

implementation

end.
