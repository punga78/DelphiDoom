{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingHiResTableBuilder                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingHiResTableBuilder.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Makes the tables that blend two colors of a palette</summary>
  IImagingHiResTableBuilder = interface
    ['{A8F5130E-7B94-4C26-95D8-60E2B4C71A39}']
    /// <summary>
    ///   The table of the blends of the colors of APalette (256 colors): IMAGING_HIRES_FACTOR
    ///   levels of 256 x 256 colors, the index of (level, first, second) is
    ///   (level * 256 + first) * 256 + second
    /// </summary>
    function Build(const APalette: TImagingPixels): TImagingPixels;
  end;

implementation

end.
