{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - contracts                                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.Intf;

{$I DelphiDoom.Texture.inc}

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image;

type
  /// <summary>Reads the files of one image format into a TTextureImage</summary>
  ITextureDecoder = interface
    /// <summary>
    /// The extension the decoder handles, in capitals with the dot, for example .BMP.
    /// </summary>
    ['{4E1B7C92-6A35-4D08-B3F1-9C20D5A87E46}']
    function GetExtension: string;
    /// <summary>
    ///   Decodes the bytes of a file into AImage. When it gives false the image can be
    ///   half written: the caller drops it
    /// </summary>
    function Decode(const ASource: TBytes; const AImage: TTextureImage): Boolean;
    /// <summary>The extension that names the format in capitals, with the dot: '.BMP'</summary>
    property Extension: string read GetExtension;
  end;

implementation

end.
