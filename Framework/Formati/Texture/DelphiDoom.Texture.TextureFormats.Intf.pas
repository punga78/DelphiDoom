{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - ITextureFormats                               }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.TextureFormats.Intf;

{$I DelphiDoom.Texture.inc}

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image, DelphiDoom.Texture.Intf;

type
  /// <summary>The decoders that the engine has, one for each extension</summary>
  ITextureFormats = interface
    ['{B90D2A6F-1E74-4C53-8A0B-37F6E1D48C95}']
    /// <summary>
    ///   The decoder for an extension. As the old GetImageFormat it takes the first of the
    ///   decoders, from the last one added, whose extension contains the text that it is
    ///   given: so '.PNG' finds the decoder of '.PNGSPRITE' when that one was added after
    ///   the one of '.PNG'. nil when there is none
    /// </summary>
    function FindDecoder(const AExtension: string): ITextureDecoder;
    /// <summary>True when an extension is exactly one of those of the decoders (not case sensitive)</summary>
    function IsKnownExtension(const AExtension: string): Boolean;
    /// <summary>The extensions in the order in which the decoders were added</summary>
    function Extensions: TArray<string>;
    /// <summary>
    ///   Decodes the bytes of a file of the format of AExtension into AImage; false when
    ///   there is no decoder for it or when the decoder fails
    /// </summary>
    function Decode(const AExtension: string; const ASource: TBytes;
      const AImage: TTextureImage): Boolean;
  end;

implementation

end.
