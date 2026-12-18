{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - ITextureJpegConverter                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.TextureJpegConverter.Intf;

{$I DelphiDoom.Texture.inc}

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image;

type
  /// <summary>Turns the bytes of a JPEG file into the bytes of an uncompressed BMP file</summary>
  ITextureJpegConverter = interface
    ['{C5A07E39-4D61-4B2F-90E8-82F1B6D3A740}']
    /// <summary>A BMP file; ETextureException (or the engine stops) when the JPEG is bad</summary>
    function ToBitmap(const ASource: TBytes): TBytes;
  end;

implementation

end.
