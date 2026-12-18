{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingSpanGrower                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingSpanGrower.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Makes bigger the 64x64 flats, with a filter</summary>
  IImagingSpanGrower = interface
    ['{E0A37B58-2C91-4D6F-8B14-A5D7F396C082}']
    /// <summary>The 4096 pixels of a 64x64 flat as 16384 pixels (128x128)</summary>
    function Grow64to128(const ASource: TImagingPixels): TImagingPixels;
    /// <summary>The 4096 pixels of a 64x64 flat as 65536 pixels (256x256)</summary>
    function Grow64to256(const ASource: TImagingPixels): TImagingPixels;
    /// <summary>The 4096 pixels of a 64x64 flat as 262144 pixels (512x512): the slow one</summary>
    function Grow64to512(const ASource: TImagingPixels): TImagingPixels;
  end;

implementation

end.
