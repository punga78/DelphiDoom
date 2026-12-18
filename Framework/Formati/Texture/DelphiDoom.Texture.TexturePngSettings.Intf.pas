{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - ITexturePngSettings                           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.TexturePngSettings.Intf;

{$I DelphiDoom.Texture.inc}

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image;

type
  /// <summary>The colors that the PNG textures treat as transparent, besides the one of the file</summary>
  ITexturePngSettings = interface
    ['{3F8C61B4-A2D5-47E9-8B03-C1D95E720A68}']
    /// <summary>The first color, in the byte order of a Windows COLORREF ($00BBGGRR)</summary>
    function GetTransparentColor: Cardinal;
    /// <summary>The second color, in the byte order of a Windows COLORREF ($00BBGGRR)</summary>
    function GetTransparentColor2: Cardinal;
    /// <summary>Also the colors made only of 00 and FF bytes with at least two FF are transparent</summary>
    function GetAssumeCommonColors: Boolean;
  end;

implementation

end.
