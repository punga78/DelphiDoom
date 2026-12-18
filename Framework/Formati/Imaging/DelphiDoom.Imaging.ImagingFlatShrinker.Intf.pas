{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingFlatShrinker                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingFlatShrinker.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>Reduces a flat of any size to the 64x64 one</summary>
  IImagingFlatShrinker = interface
    ['{19B4E7C3-5D08-4F72-A691-3E5A8D02B7F4}']
    /// <summary>
    ///   Takes the pixels of the flat (64x64 or 64x128 as they are, from 128x128 to 4096x4096 one
    ///   every so many); false when the size of the lump is not one of the flats
    /// </summary>
    function Shrink(const AFlat: TBytes; out AResult: TBytes): Boolean;
  end;

implementation

end.
