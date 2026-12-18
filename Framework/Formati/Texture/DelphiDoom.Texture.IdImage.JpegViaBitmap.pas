{******************************************************************************}
{                                                                              }
{  DelphiDoom: texture library - JPEG through the converter                    }
{                                                                              }
{  Port of renderer\Image_files.cpp of the Doom 3 GPL Source Code (id          }
{  Software). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.}
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.IdImage.JpegViaBitmap;

{$I DelphiDoom.Texture.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Rgba.Image, DelphiDoom.Texture.Intf,
  DelphiDoom.Texture.TextureJpegConverter.Intf, DelphiDoom.Texture.IdImage.Intf;

type
  /// <summary>
  ///   LoadJPG made of the JPEG converter of the engine (<c>ITextureJpegConverter</c>: the bytes of a JPEG file
  ///   become the bytes of a BMP file) and the BMP reader of Doom 3 with the rows padded as a BMP has them. The
  ///   original calls libjpeg directly; the pixels are the ones of the decoder behind the converter. Not
  ///   ported: the 4 bytes pixel of a CMYK JPEG. A JPEG the converter refuses (ETextureException) answers False.
  /// </summary>
  TIdImageJpegViaBitmap = class(TInterfacedObject, IIdImageJpegDecoder)
  strict private
    FConverter: ITextureJpegConverter;
  public
    /// <summary>
    /// Creates the decoder over the converter that turns JPEG bytes into BMP bytes.
    /// </summary>
    /// <exception cref="EArgumentNilException">AConverter is nil.</exception>
    constructor Create(const AConverter: ITextureJpegConverter);
    /// <summary>
    /// Converts the JPEG to a BMP and reads it as RGBA with the rows padded to 4 bytes.
    /// </summary>
    /// <returns>False if the converter or the BMP reader refuses the data with
    /// ETextureException.</returns>
    function Decode(const ABytes: TBytes; out AImage: TImagingRgbaImage): Boolean;
  end;

implementation

uses
  DelphiDoom.Texture.IdImage.Bmp, DelphiDoom.Texture.Types;

{ TIdImageJpegViaBitmap }

constructor TIdImageJpegViaBitmap.Create(const AConverter: ITextureJpegConverter);
begin
  inherited Create;
  if not Assigned(AConverter) then
    raise EArgumentNilException.Create('AConverter');
  FConverter := AConverter;
end;

function TIdImageJpegViaBitmap.Decode(const ABytes: TBytes; out AImage: TImagingRgbaImage): Boolean;
begin
  AImage := Default(TImagingRgbaImage);
  try
    AImage := TIdBmpReader.Read(FConverter.ToBitmap(ABytes), 'jpeg', True);
    Result := True;
  except
    on ETextureException do
      Result := False;
  end;
end;

end.