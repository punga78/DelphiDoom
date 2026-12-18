{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingColorPatchBuilder                     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingColorPatchBuilder.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>A patch of Doom from a picture of 32 bit colors (issue #242: W_TextureAsPatch)</summary>
  IImagingColorPatchBuilder = interface
    ['{7A3D5E18-B2C4-4F69-8E01-5C97D4A2B6F3}']
    /// <summary>
    ///   AColors has AHeight rows of AWidth colors ($AABBGGRR or $AARRGGBB: only "no red, green or blue" is
    ///   looked at, which is transparent whatever the alpha). The other colors become the nearest of APalette
    ///   (256 colors; index 0 included, it is an opaque pixel). The posts are at most AMaxPostLength pixels long
    ///   (IMAGING_SPRITE_POST_LENGTH for the sprites). A picture with fewer colors than its size says or a
    ///   palette with fewer than 256 raises EImagingException
    /// </summary>
    function Build(const AColors: TImagingPixels; AWidth, AHeight, ALeftOffset, ATopOffset: Integer;
      const APalette: TImagingPixels; AMaxPostLength: Integer): TBytes;
  end;

implementation

end.
