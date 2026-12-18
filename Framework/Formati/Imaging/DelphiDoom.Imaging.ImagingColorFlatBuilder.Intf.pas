{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingColorFlatBuilder                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingColorFlatBuilder.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>A flat of Doom from a picture of 32 bit colors (issue #266: R_TextureAsFlat)</summary>
  IImagingColorFlatBuilder = interface
    ['{E58B4C16-7D29-4A93-B0F4-2C6A9D1E5B87}']
    /// <summary>
    ///   AColors has AHeight rows of AWidth colors (the top byte is not looked at). False, and AFlat empty, when
    ///   a side is 0 or neither side is a multiple of the other. Otherwise AFlat is a square of palette indices,
    ///   rows from the top, whose side is the longer side of the picture taken up to a power of two from 64 to
    ///   4096 (nearest pixel; above 4096 it shrinks): the shorter side is repeated, black is looked for as
    ///   $010101 and every color becomes the nearest of APalette (256 colors). A picture with fewer colors than
    ///   its size says, a negative size or a palette with fewer than 256 raises EImagingException
    /// </summary>
    function Build(const AColors: TImagingPixels; AWidth, AHeight: Integer; const APalette: TImagingPixels;
      out AFlat: TBytes): Boolean;
  end;

implementation

end.
