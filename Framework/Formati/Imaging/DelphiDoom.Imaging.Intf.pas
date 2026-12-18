{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - the contracts                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>The color of a palette that is nearest to a given one</summary>
  IImagingColorIndex = interface
    ['{2C84E6B1-5A39-4F70-9D12-B8E0A47C6F35}']
    /// <summary>
    ///   The index (ALow..AHigh) of the color of APalette ($00BBGGRR, 256 entries) that has the
    ///   least squared distance from AColor
    /// </summary>
    function Nearest(const APalette: TImagingPixels; AColor: Cardinal;
      ALow, AHigh: Integer): Integer;
  end;

implementation

end.
