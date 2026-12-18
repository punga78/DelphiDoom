{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - ITexturePaletteSource                         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.TexturePaletteSource.Intf;

{$I DelphiDoom.Texture.inc}

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image;

type
  /// <summary>The 256 colors that a patch or a flat is read with, as $00RRGGBB</summary>
  ITexturePaletteSource = interface
    ['{7A35F0C8-D4B1-49E6-9C72-1B8E6F03A5D7}']
    /// <summary>The colors of the palette in use now (256 of them)</summary>
    function GetColors: TTexturePixels;
  end;

implementation

end.
