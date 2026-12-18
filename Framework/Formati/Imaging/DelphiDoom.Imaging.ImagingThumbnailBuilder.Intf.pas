{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingThumbnailBuilder                      }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingThumbnailBuilder.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Reduces the screen to the picture that the menu shows for a saved game</summary>
  IImagingThumbnailBuilder = interface
    ['{91F3D07A-6E52-4B84-A0C9-3D7B15E8F264}']
    /// <summary>
    ///   APixels holds ScreenHeight rows of ScreenWidth pixels of 4 bytes (B, G, R and one that
    ///   is ignored). One pixel of the view window is taken for every pixel of the thumbnail
    ///   and replaced by its nearest color of APalette (256 entries; the color 0 is never
    ///   chosen). The result holds Height rows of Width palette indices
    /// </summary>
    function Build(const ASettings: TImagingThumbnailSettings; APixels: Pointer;
      const APalette: TImagingPixels): TBytes;
  end;

implementation

end.
