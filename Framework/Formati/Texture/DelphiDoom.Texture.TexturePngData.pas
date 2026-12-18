{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - TTexturePngData                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.TexturePngData;

{$I DelphiDoom.Texture.inc}

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image;

type
  /// <summary>An image of a PNG file as the decoder reads it</summary>
  TTexturePngData = record
    Width: Integer;
    Height: Integer;
    /// <summary>True when the pixels are indices of the palette</summary>
    Indexed: Boolean;
    /// <summary>True for the color types that carry an alpha for each pixel (RGBA, gray with alpha)</summary>
    HasAlphaChannel: Boolean;
    /// <summary>True when some entry of the palette may be not opaque</summary>
    HasPaletteAlpha: Boolean;
    HasTransparentColor: Boolean;
    /// <summary>The color of the tRNS chunk, $00RRGGBB</summary>
    TransparentColor: Cardinal;
    OffsetX: Integer;
    OffsetY: Integer;
    /// <summary>Width * Height indices, or Width * Height pixels of 4 bytes (B, G, R, A)</summary>
    Pixels: TBytes;
    /// <summary>For an indexed image 256 entries of 4 bytes (B, G, R, A)</summary>
    Palette: TBytes;
  end;

implementation

end.
