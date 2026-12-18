{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingFixedColumnBuilder                    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingFixedColumnBuilder.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Makes the columns of a texture that the renderer needs at a fixed height</summary>
  IImagingFixedColumnBuilder = interface
    ['{2A96E0B8-D713-4C54-8B2F-91E4C07A5D36}']
    /// <summary>A column of AHeight pixels (1..128) repeated until it is 128 pixels tall</summary>
    function Repeat128(const ASource: TBytes; ASourceOffset, AHeight: Integer): TBytes;
    /// <summary>The pixels of a column of posts laid out in a column of AHeight pixels (0 where there is no post)</summary>
    function FromPosts(const AColumn: TBytes; AColumnOffset, AHeight: Integer): TBytes;
  end;

implementation

end.
