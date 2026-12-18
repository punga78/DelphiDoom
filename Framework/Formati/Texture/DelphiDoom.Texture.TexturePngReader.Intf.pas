{******************************************************************************}
{                                                                              }
{  DelphiDoom: Texture library - ITexturePngReader                             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Texture.TexturePngReader.Intf;

{$I DelphiDoom.Texture.inc}

interface

uses
  System.SysUtils, DelphiDoom.Texture.Types, DelphiDoom.Texture.Image,
  DelphiDoom.Texture.TexturePngData;

type
  /// <summary>Decodes the PNG files (the engine uses the PNG library)</summary>
  ITexturePngReader = interface
    ['{91D6A3E0-5B82-4C17-A4F9-0E7B2C58D361}']
    /// <summary>False with a message when the file cannot be decoded</summary>
    function Read(const ASource: TBytes; out AData: TTexturePngData; out AMessage: string): Boolean;
  end;

implementation

end.
