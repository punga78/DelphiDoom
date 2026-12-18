{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingFlatReader                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingFlatReader.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Converts the lump of a flat to 32 bit pixels</summary>
  IImagingFlatReader = interface
    ['{5F82D1A4-93C6-4E07-B5A9-7D40C2E8136B}']
    /// <summary>The pixels of the flat</summary>
    /// <param name="ALump">The bytes of the lump</param>
    /// <param name="APalette">The 256 colors of the palette</param>
    /// <param name="AInfoSizeIndex">The size that FLATINFO gave to the flat (0: it comes from the length of the lump)</param>
    function Read(const ALump: TBytes; const APalette: TImagingPixels;
      AInfoSizeIndex: Integer): TImagingFlatImage;
  end;

implementation

end.
