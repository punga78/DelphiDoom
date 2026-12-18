{******************************************************************************}
{                                                                              }
{  DelphiDoom: Imaging library - IImagingRandom                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Imaging.ImagingRandom.Intf;

{$I DelphiDoom.Imaging.inc}

interface

uses
  System.SysUtils, DelphiDoom.Imaging.Types;

type
  /// <summary>A source of random bytes (the engine gives the one that its demos need)</summary>
  IImagingRandom = interface
    ['{63B90E2A-F514-48D7-A3C6-1D82E57F0B94}']
    /// <summary>The next random byte</summary>
    function NextByte: Byte;
  end;

implementation

end.
