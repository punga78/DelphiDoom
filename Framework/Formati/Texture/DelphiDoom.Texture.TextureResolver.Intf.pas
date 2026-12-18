{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - ITextureResolver                              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.TextureResolver.Intf;

{$I DelphiDoom.Texture.inc}

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image;

type
  /// <summary>Gives a texture by its name: what a material needs to put an image and its alpha together</summary>
  ITextureResolver = interface
    ['{E2C48B15-93A7-4F60-B1D9-5C6A07E3F842}']
    /// <summary>The image of an external texture, or nil when there is none; the caller owns it</summary>
    function Load(const AName: string): TTextureImage;
  end;

implementation

end.
